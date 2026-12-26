import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../utils/network_manager.dart';
import '../../../constants/app_haptics.dart';

class VolumeState {
  final double value;
  final bool isMuted;

  VolumeState({required this.value, required this.isMuted});

  VolumeState copyWith({double? value, bool? isMuted}) {
    return VolumeState(
      value: value ?? this.value,
      isMuted: isMuted ?? this.isMuted,
    );
  }
}

final volumeProvider = NotifierProvider<VolumeNotifier, VolumeState>(() {
  return VolumeNotifier();
});

class VolumeNotifier extends Notifier<VolumeState> {
  DateTime _lastSendTime = DateTime.fromMillisecondsSinceEpoch(0);
  StreamSubscription<DesktopStateSync>? _syncSub;

  @override
  VolumeState build() {
    _syncSub?.cancel();
    _syncSub = NetworkManager().stateSyncStream.listen((sync) {
      if (sync.volume != null || sync.muted != null) {
        state = state.copyWith(
          value: sync.volume?.clamp(0.0, 100.0),
          isMuted: sync.muted,
        );
      }
    });
    ref.onDispose(() {
      _syncSub?.cancel();
    });

    return VolumeState(value: 50.0, isMuted: false);
  }

  void updateVolume(double value) {
    final wasMuted = state.isMuted;
    final clamped = value.clamp(0.0, 100.0);
    state = state.copyWith(value: clamped, isMuted: false);

    if (clamped.toInt() % 10 == 0) {
      AppHaptics.lightImpact();
    }

    if (wasMuted) {
      NetworkManager().sendPacket({"t": "MUTE", "v": false});
      _lastSendTime = DateTime.now();
      NetworkManager().sendPacket({"t": "VOL", "v": clamped.toInt()});
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastSendTime).inMilliseconds > 50) {
      _lastSendTime = now;
      NetworkManager().sendPacket({"t": "VOL", "v": clamped.toInt()});
    }
  }

  void flushVolume() {
    NetworkManager().sendPacket({"t": "VOL", "v": state.value.toInt()});
  }

  void toggleMute() {
    final newState = !state.isMuted;
    state = state.copyWith(isMuted: newState);
    AppHaptics.mediumImpact();

    NetworkManager().sendPacket({"t": "MUTE", "v": newState});
  }
}
