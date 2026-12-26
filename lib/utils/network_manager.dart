import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'device_telemetry_service.dart';

enum NetworkConnectionState {
  disconnected,
  discovering,
  waitingApproval,
  connected,
}

class DiscoveredHost {
  final String ip;
  final String hostName;
  final int dataPort;
  final int wsPort;
  DateTime lastSeen;

  DiscoveredHost({
    required this.ip,
    required this.hostName,
    required this.dataPort,
    this.wsPort = 44445,
    required this.lastSeen,
  });
}

class DesktopStateSync {
  final double? volume;
  final bool? muted;
  final double? brightness;
  final bool? mediaActive;
  final String? mediaTitle;
  final String? mediaArtist;
  final String? mediaAlbum;
  final bool? mediaIsPlaying;
  final String? mediaArtworkBase64;

  const DesktopStateSync({
    this.volume,
    this.muted,
    this.brightness,
    this.mediaActive,
    this.mediaTitle,
    this.mediaArtist,
    this.mediaAlbum,
    this.mediaIsPlaying,
    this.mediaArtworkBase64,
  });
}

class NetworkManager {
  static final NetworkManager _instance = NetworkManager._internal();
  factory NetworkManager() => _instance;
  NetworkManager._internal() {
    _loadPairedHosts();
  }

  final List<RawDatagramSocket> _senderSockets = [];
  final List<RawDatagramSocket> _discoverySockets = [];

  WebSocket? _webSocket;
  Timer? _reconnectTimer;
  Timer? _staleHostTimer;

  final StreamController<NetworkConnectionState> _connectionStateController =
      StreamController<NetworkConnectionState>.broadcast();
  Stream<NetworkConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  final StreamController<List<DiscoveredHost>> _discoveredHostsController =
      StreamController<List<DiscoveredHost>>.broadcast();
  Stream<List<DiscoveredHost>> get discoveredHostsStream =>
      _discoveredHostsController.stream;

  final StreamController<DesktopStateSync> _stateSyncController =
      StreamController<DesktopStateSync>.broadcast();
  Stream<DesktopStateSync> get stateSyncStream => _stateSyncController.stream;

  final StreamController<String> _errorController =
      StreamController<String>.broadcast();
  Stream<String> get errorStream => _errorController.stream;

  NetworkConnectionState _currentState = NetworkConnectionState.disconnected;
  NetworkConnectionState get currentState => _currentState;

  final List<DiscoveredHost> _discoveredHosts = [];
  List<DiscoveredHost> get discoveredHosts =>
      List.unmodifiable(_discoveredHosts);

  List<String> _pairedHostIps = [];
  String? _lastPairedHostIp;

  DiscoveredHost? _activeHost;
  DiscoveredHost? get activeHost => _activeHost;

  String deviceName = "MotionBridge";
  String deviceId = "unknown";
  final int localPort = 5000;
  final int hostBroadcastPort = 44446;

  Future<void> _loadPairedHosts() async {
    final prefs = await SharedPreferences.getInstance();
    _pairedHostIps = prefs.getStringList('paired_hosts') ?? [];
    _lastPairedHostIp = prefs.getString('last_paired_host');
  }

  Future<void> _savePairedHost(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_paired_host', ip);
    _lastPairedHostIp = ip;
    if (!_pairedHostIps.contains(ip)) {
      _pairedHostIps.add(ip);
      await prefs.setStringList('paired_hosts', _pairedHostIps);
    }
  }

  Future<void> unpairHost() async {
    if (_webSocket != null && _webSocket!.readyState == WebSocket.open) {
      try {
        _webSocket!.add(
          jsonEncode({"type": "unpair_request", "device_id": deviceId}),
        );
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_paired_host');
    await prefs.remove('paired_hosts');
    _lastPairedHostIp = null;
    _pairedHostIps.clear();
    disconnect();
  }

  void sendPacket(Map<String, dynamic> data) {
    if (_currentState != NetworkConnectionState.connected ||
        _activeHost == null) {
      return;
    }

    try {
      final jsonString = jsonEncode(data);
      final String type = data['t'] ?? '';
      if (type == 'C' ||
          type == 'DOUBLE_CLICK' ||
          type == 'TAP_4' ||
          type == 'DRAG_START' ||
          type == 'DRAG_END' ||
          type == 'SWIPE_3' ||
          type == 'DICT' ||
          type == 'CLIP' ||
          type == 'VOL' ||
          type == 'MUTE' ||
          type == 'MEDIA' ||
          type == 'SYS' ||
          type == 'COPY' ||
          type == 'PASTE' ||
          type == 'AM_MODE' ||
          type == 'AM_SENS') {
        if (_webSocket != null && _webSocket!.readyState == WebSocket.open) {
          _webSocket!.add(jsonString);
          if (kDebugMode) {
            print("Sent via WebSocket: $jsonString");
          }
        }
      } else {
        if (_senderSockets.isEmpty) {
          return;
        }
        if (kDebugMode) {
          print("Sent via UDP: $jsonString");
        }
        final bytes = utf8.encode(jsonString);
        for (final socket in _senderSockets) {
          socket.send(
            bytes,
            InternetAddress(_activeHost!.ip),
            _activeHost!.dataPort,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print("Packet send error: $e");
      }
    }
  }

  void sendDictation(String text) {
    if (text.trim().isEmpty) return;
    sendPacket({"t": "DICT", "text": text, "is_final": true});
  }

  void sendLockScreen() {
    sendPacket({"t": "SYS", "action": "LOCK"});
  }

  void sendPowerOff() {
    sendPacket({"t": "SYS", "action": "POWEROFF"});
  }

  void sendReboot() {
    sendPacket({"t": "SYS", "action": "REBOOT"});
  }

  void sendAirMouseMode(bool enabled) {
    sendPacket({"t": "AM_MODE", "enabled": enabled});
  }

  void sendAirMouseSensitivity(double value) {
    sendPacket({
      "t": "AM_SENS",
      "value": double.parse(value.toStringAsFixed(1)),
    });
  }

  void sendDeviceTelemetry(Map<String, dynamic> telemetry) {
    if (_currentState != NetworkConnectionState.connected ||
        _webSocket == null ||
        _webSocket!.readyState != WebSocket.open) {
      return;
    }
    try {
      _webSocket!.add(
        jsonEncode({"type": "device_telemetry", ...telemetry}),
      );
    } catch (_) {}
  }

  void _setState(NetworkConnectionState state) {
    _currentState = state;
    _connectionStateController.add(state);
  }

  Future<void> _setupSenderSocket(InternetAddress address) async {
    try {
      final socket = await RawDatagramSocket.bind(
        address,
        localPort,
        reuseAddress: true,
        reusePort: Platform.isIOS || Platform.isMacOS,
      );
      socket.broadcastEnabled = true;
      socket.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            final msg = utf8.decode(datagram.data);
            _handleIncomingAck(msg, datagram.address);
          }
        }
      });
      _senderSockets.add(socket);
    } catch (e) {
      if (kDebugMode) {
        print("Sender socket bind failed on ${address.address}: $e");
      }
    }
  }

  Future<void> _ensureSenderSocketsBound() async {
    if (_senderSockets.isNotEmpty) return;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: true,
      );
      if (interfaces.isEmpty) {
        await _setupSenderSocket(InternetAddress.anyIPv4);
        return;
      }
      bool bound = false;
      for (final iface in interfaces) {
        if (iface.name.contains('lo') && interfaces.length > 1) continue;
        for (final addr in iface.addresses) {
          await _setupSenderSocket(addr.address.isNotEmpty ? addr : InternetAddress.anyIPv4);
          bound = true;
        }
      }
      if (!bound) {
        await _setupSenderSocket(InternetAddress.anyIPv4);
      }
    } catch (_) {
      await _setupSenderSocket(InternetAddress.anyIPv4);
    }
  }

  Future<void> startDiscovery({
    required String name,
    required String id,
  }) async {
    deviceName = name;
    deviceId = id;

    if (_currentState != NetworkConnectionState.disconnected) return;
    _setState(NetworkConnectionState.discovering);
    _discoveredHosts.clear();
    _discoveredHostsController.add(List.from(_discoveredHosts));

    try {
      Future<void> setupDiscoverySocket(InternetAddress address) async {
        try {
          final socket = await RawDatagramSocket.bind(
            address,
            hostBroadcastPort,
            reuseAddress: true,
            reusePort: Platform.isIOS || Platform.isMacOS,
          );
          socket.broadcastEnabled = true;
          socket.listen((RawSocketEvent event) {
            if (event == RawSocketEvent.read) {
              final datagram = socket.receive();
              if (datagram != null) {
                final msg = utf8.decode(datagram.data);
                _handleIncomingBroadcast(msg, datagram.address);
              }
            }
          });
          _discoverySockets.add(socket);
        } catch (e) {
          if (kDebugMode) {
            print("Discovery socket bind failed on ${address.address}: $e");
          }
        }
      }

      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: true,
      );

      await setupDiscoverySocket(InternetAddress.anyIPv4);

      if (interfaces.isEmpty) {
        await _setupSenderSocket(InternetAddress.anyIPv4);
      } else {
        bool senderBound = false;
        for (final interface in interfaces) {
          if (interface.name.contains('lo') && interfaces.length > 1) continue;

          for (final addr in interface.addresses) {
            await _setupSenderSocket(addr);
            await setupDiscoverySocket(addr);
            senderBound = true;
          }
        }

        if (!senderBound) {
          await _setupSenderSocket(InternetAddress.anyIPv4);
        }
      }

      _staleHostTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        final now = DateTime.now();
        bool changed = false;
        _discoveredHosts.removeWhere((host) {
          final stale = now.difference(host.lastSeen).inSeconds > 10;
          if (stale) changed = true;
          return stale;
        });
        if (changed) {
          _discoveredHostsController.add(List.from(_discoveredHosts));
        }
      });
    } catch (e) {
      if (kDebugMode) {
        print("Start discovery failed: $e");
      }
      stopDiscovery();
    }
  }

  void _handleIncomingBroadcast(String msg, InternetAddress senderIp) {
    try {
      final json = jsonDecode(msg);
      if (json['type'] == 'host_announcement') {
        final hostName = json['host_name'] ?? "Unknown Host";
        final dataPort = json['data_port'] ?? 44444;
        final wsPort = json['ws_port'] ?? 44445;

        final existingIdx = _discoveredHosts.indexWhere(
          (h) => h.ip == senderIp.address,
        );
        if (existingIdx >= 0) {
          _discoveredHosts[existingIdx] = DiscoveredHost(
            ip: senderIp.address,
            hostName: hostName,
            dataPort: dataPort,
            wsPort: wsPort,
            lastSeen: DateTime.now(),
          );
          _discoveredHostsController.add(List.from(_discoveredHosts));
        } else {
          final newHost = DiscoveredHost(
            ip: senderIp.address,
            hostName: hostName,
            dataPort: dataPort,
            wsPort: wsPort,
            lastSeen: DateTime.now(),
          );
          _discoveredHosts.add(newHost);
          _discoveredHostsController.add(List.from(_discoveredHosts));

          if (_currentState == NetworkConnectionState.discovering &&
              senderIp.address == _lastPairedHostIp) {
            connectToHost(newHost);
          }
        }
      }
    } catch (_) {
      // Ignore parse errors from unknown packets
    }
  }

  void _handleIncomingAck(String msg, InternetAddress senderIp) {
    try {
      final json = jsonDecode(msg);
      if (json['type'] == 'disconnect') {
        disconnect();
      }
    } catch (e) {
      if (kDebugMode) {
        print("Incoming ack error: $e");
      }
    }
  }

  Future<void> connectManual({
    required String ip,
    String hostName = 'Desktop',
    int dataPort = 44444,
    int wsPort = 44445,
  }) async {
    await _ensureSenderSocketsBound();
    final host = DiscoveredHost(
      ip: ip.trim(),
      hostName: hostName,
      dataPort: dataPort,
      wsPort: wsPort,
      lastSeen: DateTime.now(),
    );
    connectToHost(host);
  }

  /// Parses QR payload emitted by motionbridge-desktop:
  /// {"type":"motionbridge_qr","host_name":"...","ips":["..."],"data_port":44444,"ws_port":44445}
  Future<bool> connectFromQrPayload(String raw) async {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic>) return false;
      if (decoded['type'] != 'motionbridge_qr') return false;

      final String hostName = (decoded['host_name'] as String?) ?? 'Desktop';
      final int dataPort = (decoded['data_port'] as num?)?.toInt() ?? 44444;
      final int wsPort = (decoded['ws_port'] as num?)?.toInt() ?? 44445;

      final List<String> candidateIps = [];
      if (decoded['ips'] is List) {
        for (final entry in decoded['ips']) {
          if (entry is String && entry.trim().isNotEmpty) {
            candidateIps.add(entry.trim());
          }
        }
      } else if (decoded['ip'] is String) {
        candidateIps.add((decoded['ip'] as String).trim());
      }

      if (candidateIps.isEmpty) return false;

      // Probe all candidate IPs concurrently to avoid sequential timeout delays
      final probeResults = await Future.wait(
        candidateIps.map((ip) async {
          try {
            final probe = await Socket.connect(
              ip,
              wsPort,
              timeout: const Duration(milliseconds: 1000),
            );
            await probe.close();
            return ip;
          } catch (_) {
            return null;
          }
        }),
      );

      final String? reachableIp = probeResults.firstWhere(
        (ip) => ip != null,
        orElse: () => null,
      );
      if (reachableIp == null) {
        _errorController.add('Host unreachable (${candidateIps.first}:$wsPort)');
        return false;
      }

      await connectManual(
        ip: reachableIp,
        hostName: hostName,
        dataPort: dataPort,
        wsPort: wsPort,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  void connectToHost(DiscoveredHost host) {
    _activeHost = host;

    _webSocket?.close();
    _webSocket = null;
    _reconnectTimer?.cancel();

    _setState(NetworkConnectionState.waitingApproval);

    _connectWebSocket(host.ip, host.wsPort);
  }

  Future<void> _connectWebSocket(String ip, int port) async {
    await _ensureSenderSocketsBound();
    try {
      final wsUrl = 'ws://$ip:$port';
      _webSocket = await WebSocket.connect(
        wsUrl,
      ).timeout(const Duration(seconds: 5));

      final initialTelemetry = await DeviceTelemetryService.collectSnapshot(
        deviceId: deviceId,
        includeClipboard: false,
      );

      _webSocket!.add(
        jsonEncode({
          "type": "connection_request",
          "device_id": deviceId,
          "device_name": deviceName,
          "telemetry": initialTelemetry,
        }),
      );

      _webSocket!.listen(
        (message) {
          try {
            final json = jsonDecode(message);
            final type = json['type'];
            if (type == 'connection_rejected') {
              final reason = (json['reason'] as String?) ?? 'Declined';
              _errorController.add(reason);
              disconnect();
            } else if (type == 'pairing_failed') {
              final reason = (json['reason'] as String?) ?? 'Pairing failed';
              _errorController.add(reason);
              disconnect();
            } else if (type == 'connection_accepted') {
              final String? pairingCode = json['pairing_code'];
              if (pairingCode != null) {
                _webSocket!.add(
                  jsonEncode({
                    "type": "pairing_request",
                    "device_id": deviceId,
                    "pairing_code": pairingCode,
                  }),
                );
              }
            } else if (type == 'pairing_success') {
              _savePairedHost(ip);
              _setState(NetworkConnectionState.connected);
              unawaited(DeviceTelemetryService.pushTelemetryNow());
            } else if (type == 'state_sync') {
              _stateSyncController.add(
                DesktopStateSync(
                  volume: (json['volume'] as num?)?.toDouble(),
                  muted: json['muted'] as bool?,
                  brightness: (json['brightness'] as num?)?.toDouble(),
                  mediaActive: json['media_active'] as bool?,
                  mediaTitle: json['media_title'] as String?,
                  mediaArtist: json['media_artist'] as String?,
                  mediaAlbum: json['media_album'] as String?,
                  mediaIsPlaying: json['media_is_playing'] as bool?,
                  mediaArtworkBase64: json['media_artwork_base64'] as String?,
                ),
              );
            } else if (type == 'phone_media') {
              final action = json['action'] as String?;
              if (action != null) {
                unawaited(DeviceTelemetryService.handlePhoneMediaCommand(action));
              }
            } else if (type == 'phone_volume') {
              final vol = (json['volume'] as num?)?.toInt();
              final mute = json['mute'] as bool?;
              unawaited(
                DeviceTelemetryService.handlePhoneVolumeCommand(
                  volume: vol,
                  mute: mute,
                ),
              );
            } else if (type == 'disconnect') {
              disconnect();
            }
          } catch (_) {
            // Ignore parse errors
          }
        },
        onDone: () => _handleWsDisconnect(),
        onError: (_) => _handleWsDisconnect(),
      );

      _reconnectTimer?.cancel();
    } catch (e) {
      if (kDebugMode) {
        print("WebSocket connection failed: $e");
      }
      _errorController.add('Connection failed ($ip:$port)');
      disconnect();
    }
  }

  void _handleWsDisconnect() {
    _webSocket?.close();
    _webSocket = null;

    if (_activeHost != null &&
        _currentState != NetworkConnectionState.disconnected &&
        _currentState != NetworkConnectionState.discovering) {
      _setState(NetworkConnectionState.waitingApproval);

      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(const Duration(seconds: 3), () {
        if (_activeHost != null) {
          connectToHost(_activeHost!);
        }
      });
    }
  }

  void disconnect() {
    _activeHost = null;
    _webSocket?.close();
    _webSocket = null;
    _reconnectTimer?.cancel();
    _discoveredHosts.clear();
    _discoveredHostsController.add([]);

    _setState(NetworkConnectionState.discovering);
  }

  void stopDiscovery() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _staleHostTimer?.cancel();
    _staleHostTimer = null;

    for (final s in _senderSockets) {
      s.close();
    }
    _senderSockets.clear();

    for (final s in _discoverySockets) {
      s.close();
    }
    _discoverySockets.clear();

    if (_currentState != NetworkConnectionState.disconnected) {
      _setState(NetworkConnectionState.disconnected);
    }
  }
}
