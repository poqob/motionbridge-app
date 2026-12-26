import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'network_manager.dart';

class DeviceTelemetryService {
  static const MethodChannel _deviceChannel = MethodChannel(
    'com.motionbridge.app/device',
  );

  static String _activeSurface = 'trackpad';
  static bool _airMouseActive = false;
  static double? _touchXNorm;
  static double? _touchYNorm;
  static bool _isTouching = false;
  static String? _dictationText;
  static DateTime _lastLivePush = DateTime.fromMillisecondsSinceEpoch(0);

  static void updateLiveInteraction({
    String? activeSurface,
    bool? airMouseActive,
    double? touchXNorm,
    double? touchYNorm,
    bool? isTouching,
    String? dictationText,
    bool clearTouch = false,
    bool pushNow = false,
  }) {
    if (activeSurface != null) _activeSurface = activeSurface;
    if (airMouseActive != null) _airMouseActive = airMouseActive;
    if (clearTouch) {
      _touchXNorm = null;
      _touchYNorm = null;
      _isTouching = false;
    } else {
      if (touchXNorm != null) _touchXNorm = touchXNorm.clamp(0.0, 1.0);
      if (touchYNorm != null) _touchYNorm = touchYNorm.clamp(0.0, 1.0);
      if (isTouching != null) _isTouching = isTouching;
    }
    if (dictationText != null) {
      _dictationText = dictationText.isEmpty ? null : dictationText;
    }

    if (pushNow) {
      final now = DateTime.now();
      if (!_isTouching ||
          now.difference(_lastLivePush).inMilliseconds >= 80) {
        _lastLivePush = now;
        unawaited(pushTelemetryNow());
      }
    }
  }

  static Future<bool> isMediaAccessGranted() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _deviceChannel.invokeMethod<bool>(
        'isMediaAccessGranted',
      );
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openNotificationListenerSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _deviceChannel.invokeMethod<bool>(
        'openNotificationListenerSettings',
      );
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> handlePhoneMediaCommand(String action) async {
    if (!Platform.isAndroid || action.isEmpty) return;
    try {
      await _deviceChannel.invokeMethod<bool>('controlPhoneMedia', {
        'action': action,
      });
      await Future.delayed(const Duration(milliseconds: 180));
      await pushTelemetryNow();
    } catch (_) {}
  }

  static Future<void> handlePhoneVolumeCommand({
    int? volume,
    bool? mute,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _deviceChannel.invokeMethod<bool>('setPhoneVolume', {
        'volume': volume,
        'mute': mute,
      });
      await pushTelemetryNow();
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> collectSnapshot({
    String? deviceId,
    bool includeClipboard = true,
  }) async {
    final Map<String, dynamic> data = {
      'device_id': deviceId ?? NetworkManager().deviceId,
      'device_name': NetworkManager().deviceName,
      'active_surface': _activeSurface,
      'air_mouse_active': _airMouseActive,
      'is_touching': _isTouching,
      'touch_x_norm': _touchXNorm,
      'touch_y_norm': _touchYNorm,
      'dictation_text': _dictationText,
    };

    try {
      final views = ui.PlatformDispatcher.instance.views;
      if (views.isNotEmpty) {
        final view = views.first;
        final phys = view.physicalSize;
        final dpr = view.devicePixelRatio > 0 ? view.devicePixelRatio : 1.0;
        data['screen_width_px'] = phys.width.round();
        data['screen_height_px'] = phys.height.round();
        data['screen_width_dp'] = (phys.width / dpr).round();
        data['screen_height_dp'] = (phys.height / dpr).round();
        data['orientation'] = phys.width > phys.height
            ? 'landscapeLeft'
            : 'portrait';
      }
    } catch (_) {}

    if (Platform.isAndroid) {
      try {
        final nativeMap = await _deviceChannel.invokeMapMethod<String, dynamic>(
          'getDeviceTelemetry',
        );
        if (nativeMap != null) {
          data.addAll(nativeMap);
        }
      } catch (_) {}

      try {
        final rot = await _deviceChannel.invokeMethod<int>('getRotation');
        if (rot != null) {
          data['orientation'] = switch (rot) {
            90 => 'landscapeLeft',
            180 => 'portraitUp',
            270 => 'landscapeRight',
            _ => 'portrait',
          };
        }
      } catch (_) {}
    } else {
      data['os_version'] = Platform.operatingSystemVersion;
    }

    if (includeClipboard) {
      try {
        final clip = await Clipboard.getData(Clipboard.kTextPlain);
        final text = clip?.text?.trim();
        if (text != null && text.isNotEmpty) {
          data['clipboard_preview'] = text.length > 240
              ? '${text.substring(0, 240)}...'
              : text;
        } else {
          data['clipboard_preview'] = '';
        }
      } catch (_) {}
    }

    return data;
  }

  static Future<void> pushTelemetryNow() async {
    if (NetworkManager().currentState != NetworkConnectionState.connected) {
      return;
    }
    final snapshot = await collectSnapshot();
    NetworkManager().sendDeviceTelemetry(snapshot);
  }
}
