import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../../utils/device_telemetry_service.dart';
import '../../../utils/network_manager.dart';
import '../../settings/logic/settings_provider.dart';

enum DeviceOrientation { portrait, landscapeLeft, landscapeRight, portraitUp }

class AirMouseState {
  final bool isClutchEngaged;
  final bool isGyroscopeAvailable;
  final DeviceOrientation orientation;

  AirMouseState({
    this.isClutchEngaged = false,
    this.isGyroscopeAvailable = false,
    this.orientation = DeviceOrientation.portrait,
  });

  AirMouseState copyWith({
    bool? isClutchEngaged,
    bool? isGyroscopeAvailable,
    DeviceOrientation? orientation,
  }) {
    return AirMouseState(
      isClutchEngaged: isClutchEngaged ?? this.isClutchEngaged,
      isGyroscopeAvailable: isGyroscopeAvailable ?? this.isGyroscopeAvailable,
      orientation: orientation ?? this.orientation,
    );
  }
}

/// Projects body-frame gyroscope angular velocity (rad/s) into gravity-aligned
/// world screen coordinates `(mouseX, mouseY)` in `[-1.0, 1.0]`.
///
/// - Horizontal (`mouseX`) measures rotation around the world vertical (gravity)
///   axis so natural left/right wrist sweeps move the cursor regardless of phone
///   pitch/tilt angle, while barrel-rolling the phone produces zero X drift.
/// - Vertical (`mouseY`) measures pitch around the world-horizontal screen-right
///   axis.
Offset projectAirMouseGyro({
  required double wx,
  required double wy,
  required double wz,
  required double gx,
  required double gy,
  required double gz,
  required DeviceOrientation orientation,
}) {
  final gNorm = math.sqrt(gx * gx + gy * gy + gz * gz);
  final double gHatX;
  final double gHatY;
  final double gHatZ;
  if (gNorm > 0.5) {
    gHatX = gx / gNorm;
    gHatY = gy / gNorm;
    gHatZ = gz / gNorm;
  } else {
    gHatX = 0.0;
    gHatY = 0.0;
    gHatZ = 1.0;
  }

  // World yaw around +g_hat: sweeping phone right is negative rotation around +g_hat.
  final double omegaYaw = wx * gHatX + wy * gHatY + wz * gHatZ;
  final double yawVel = -omegaYaw;

  // Nominal screen-right axis in device body frame
  final (double ux, double uy, double uz) = switch (orientation) {
    DeviceOrientation.portrait => (1.0, 0.0, 0.0),
    DeviceOrientation.portraitUp => (-1.0, 0.0, 0.0),
    DeviceOrientation.landscapeLeft => (0.0, -1.0, 0.0),
    DeviceOrientation.landscapeRight => (0.0, 1.0, 0.0),
  };

  // When tilted at least ~15 deg, cross(g_hat, screen_normal_Z) directly gives
  // real-world screen-right regardless of OS rotation metadata.
  // When nearly flat, use the OS orientation screen-right vector.
  final tiltHoriz = math.sqrt(gHatX * gHatX + gHatY * gHatY);
  double rx;
  double ry;
  double rz;
  if (tiltHoriz > 0.26) {
    // g_hat x (0, 0, 1) = (gHatY, -gHatX, 0)
    rx = gHatY / tiltHoriz;
    ry = -gHatX / tiltHoriz;
    rz = 0.0;
  } else {
    final dotUG = ux * gHatX + uy * gHatY + uz * gHatZ;
    rx = ux - dotUG * gHatX;
    ry = uy - dotUG * gHatY;
    rz = uz - dotUG * gHatZ;
    final rNorm = math.sqrt(rx * rx + ry * ry + rz * rz);
    if (rNorm > 0.15) {
      rx /= rNorm;
      ry /= rNorm;
      rz /= rNorm;
    } else {
      rx = ux;
      ry = uy;
      rz = uz;
    }
  }

  // Tilting top of screen UP is positive rotation around screen-right -> cursor UP (-Y)
  final double omegaPitch = wx * rx + wy * ry + wz * rz;
  final double pitchVel = -omegaPitch;

  const double radialDeadzone = 0.03;
  final rawMag = math.sqrt(yawVel * yawVel + pitchVel * pitchVel);
  if (rawMag < radialDeadzone) {
    return Offset.zero;
  }

  final effectiveMag = rawMag - radialDeadzone;
  final scaled = effectiveMag / 2.2;
  final curved = math.pow(scaled, 1.18).toDouble().clamp(0.0, 1.0);
  final mouseX = ((yawVel / rawMag) * curved).clamp(-1.0, 1.0);
  final mouseY = ((pitchVel / rawMag) * curved).clamp(-1.0, 1.0);

  return Offset(mouseX, mouseY);
}

class AirMouseNotifier extends Notifier<AirMouseState> {
  static const MethodChannel _deviceChannel = MethodChannel(
    'com.motionbridge.app/device',
  );

  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  StreamSubscription<AccelerometerEvent>? _accelSubscription;
  DateTime _lastSendTime = DateTime.now();

  double _gx = 0.0;
  double _gy = 0.0;
  double _gz = 9.81;
  bool _hasGravity = false;

  @override
  AirMouseState build() {
    ref.onDispose(() {
      _gyroscopeSubscription?.cancel();
      _gyroscopeSubscription = null;
      _accelSubscription?.cancel();
      _accelSubscription = null;
    });
    return AirMouseState();
  }

  Future<void> syncDeviceOrientation({required bool isLandscape}) async {
    if (Platform.isAndroid) {
      try {
        final int? degrees = await _deviceChannel.invokeMethod<int>(
          'getRotation',
        );
        final resolved = switch (degrees) {
          90 => DeviceOrientation.landscapeLeft,
          180 => DeviceOrientation.portraitUp,
          270 => DeviceOrientation.landscapeRight,
          _ => DeviceOrientation.portrait,
        };
        updateOrientation(resolved);
        return;
      } catch (_) {}
    }
    updateOrientation(
      isLandscape
          ? DeviceOrientation.landscapeLeft
          : DeviceOrientation.portrait,
    );
  }

  void updateOrientation(DeviceOrientation orientation) {
    if (state.orientation != orientation) {
      state = state.copyWith(orientation: orientation);
      if (kDebugMode) {
        print('[AirMouse] Orientation: $orientation');
      }
    }
  }

  void _send(String type, Map<String, dynamic> data) {
    final Map<String, dynamic> payload = {"t": type};
    data.forEach((key, value) {
      if (value is double) {
        payload[key] = double.parse(value.toStringAsFixed(3));
      } else {
        payload[key] = value;
      }
    });
    NetworkManager().sendPacket(payload);
  }

  void _startSensors() {
    if (kDebugMode) {
      print('[AirMouse] Starting gravity-aligned gyroscope + accelerometer...');
    }

    _gyroscopeSubscription?.cancel();
    _accelSubscription?.cancel();
    _hasGravity = false;

    _accelSubscription =
        accelerometerEventStream(
          samplingPeriod: const Duration(milliseconds: 16),
        ).listen(
          (AccelerometerEvent event) {
            if (!_hasGravity) {
              _gx = event.x;
              _gy = event.y;
              _gz = event.z;
              _hasGravity = true;
            } else {
              const double alpha = 0.15;
              _gx += alpha * (event.x - _gx);
              _gy += alpha * (event.y - _gy);
              _gz += alpha * (event.z - _gz);
            }
          },
          onError: (_) {},
        );

    _gyroscopeSubscription =
        gyroscopeEventStream(
          samplingPeriod: const Duration(milliseconds: 16),
        ).listen(
          (GyroscopeEvent event) {
            if (!state.isClutchEngaged) return;

            final maxFps = ref.read(settingsProvider).maxFps;
            final intervalMs = 1000 ~/ maxFps;

            final now = DateTime.now();
            if (now.difference(_lastSendTime).inMilliseconds < intervalMs) {
              return;
            }
            _lastSendTime = now;

            final projected = projectAirMouseGyro(
              wx: event.x,
              wy: event.y,
              wz: event.z,
              gx: _gx,
              gy: _gy,
              gz: _gz,
              orientation: state.orientation,
            );

            if (projected == Offset.zero) return;

            _send("AM_M", {"x": projected.dx, "y": projected.dy, "z": 0.0});
          },
          onError: (error) {
            if (kDebugMode) {
              print('[AirMouse] Gyroscope error: $error');
            }
            state = state.copyWith(isGyroscopeAvailable: false);
          },
        );

    state = state.copyWith(isGyroscopeAvailable: true);
  }

  void _stopSensors() {
    if (kDebugMode) {
      print('[AirMouse] Stopping sensors...');
    }
    _gyroscopeSubscription?.cancel();
    _gyroscopeSubscription = null;
    _accelSubscription?.cancel();
    _accelSubscription = null;
    state = state.copyWith(isGyroscopeAvailable: false);
  }

  void engageClutch() {
    if (state.isClutchEngaged) return;
    state = state.copyWith(isClutchEngaged: true);
    DeviceTelemetryService.updateLiveInteraction(
      activeSurface: 'air_mouse',
      airMouseActive: true,
      pushNow: true,
    );
    _startSensors();
  }

  void releaseClutch() {
    if (!state.isClutchEngaged) return;
    state = state.copyWith(isClutchEngaged: false);
    DeviceTelemetryService.updateLiveInteraction(
      airMouseActive: false,
      pushNow: true,
    );
    _stopSensors();
  }

  void sendModeEnabled() {
    NetworkManager().sendAirMouseMode(true);
    sendSensitivity(ref.read(settingsProvider).airMouseSensitivity);
    DeviceTelemetryService.updateLiveInteraction(
      activeSurface: 'air_mouse',
      pushNow: true,
    );
  }

  void sendModeDisabled() {
    NetworkManager().sendAirMouseMode(false);
    DeviceTelemetryService.updateLiveInteraction(
      activeSurface: 'trackpad',
      airMouseActive: false,
      pushNow: true,
    );
  }

  void stopIfEngaged() {
    if (state.isClutchEngaged) {
      releaseClutch();
      sendModeDisabled();
    }
  }

  void leftClick() {
    NetworkManager().sendPacket({"t": "C", "b": 0});
  }

  void rightClick() {
    NetworkManager().sendPacket({"t": "C", "b": 1});
  }

  void sendSensitivity(double value) {
    NetworkManager().sendAirMouseSensitivity(value);
  }
}

final airMouseProvider = NotifierProvider<AirMouseNotifier, AirMouseState>(() {
  return AirMouseNotifier();
});
