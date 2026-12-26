import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motion_bridge/utils/network_manager.dart';

class DesktopMediaState {
  final bool isActive;
  final String title;
  final String? artist;
  final String? album;
  final bool isPlaying;
  final Uint8List? artworkBytes;

  const DesktopMediaState({
    this.isActive = false,
    this.title = '',
    this.artist,
    this.album,
    this.isPlaying = false,
    this.artworkBytes,
  });
}

class DesktopMediaNotifier extends Notifier<DesktopMediaState> {
  StreamSubscription<DesktopStateSync>? _syncSub;
  String? _lastArtB64;
  Uint8List? _lastArtBytes;

  @override
  DesktopMediaState build() {
    _syncSub?.cancel();
    _syncSub = NetworkManager().stateSyncStream.listen((sync) {
      if (sync.mediaActive == false) {
        state = const DesktopMediaState();
        return;
      }
      if (sync.mediaActive == true || sync.mediaTitle != null) {
        Uint8List? artBytes = _lastArtBytes;
        if (sync.mediaArtworkBase64 != _lastArtB64) {
          _lastArtB64 = sync.mediaArtworkBase64;
          if (sync.mediaArtworkBase64 != null &&
              sync.mediaArtworkBase64!.isNotEmpty) {
            try {
              artBytes = base64Decode(sync.mediaArtworkBase64!);
            } catch (_) {
              artBytes = null;
            }
          } else {
            artBytes = null;
          }
          _lastArtBytes = artBytes;
        }

        state = DesktopMediaState(
          isActive: true,
          title: sync.mediaTitle ?? state.title,
          artist: sync.mediaArtist,
          album: sync.mediaAlbum,
          isPlaying: sync.mediaIsPlaying ?? state.isPlaying,
          artworkBytes: artBytes,
        );
      }
    });

    ref.onDispose(() {
      _syncSub?.cancel();
    });

    return const DesktopMediaState();
  }
}

final desktopMediaProvider =
    NotifierProvider<DesktopMediaNotifier, DesktopMediaState>(
      DesktopMediaNotifier.new,
    );

class MediaController {
  final NetworkManager _networkManager;

  MediaController(this._networkManager);

  void play() {
    _networkManager.sendPacket({"t": "MEDIA", "action": "PLAY"});
  }

  void pause() {
    _networkManager.sendPacket({"t": "MEDIA", "action": "PAUSE"});
  }

  void next() {
    _networkManager.sendPacket({"t": "MEDIA", "action": "NEXT"});
  }

  void previous() {
    _networkManager.sendPacket({"t": "MEDIA", "action": "PREV"});
  }
}

final mediaController = MediaController(NetworkManager());
