import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motion_bridge/constants/app_haptics.dart';
import 'package:motion_bridge/l10n/app_localizations.dart';
import 'package:motion_bridge/utils/network_manager.dart';
import '../logic/air_mouse_provider.dart';

class AirMouseView extends ConsumerStatefulWidget {
  const AirMouseView({super.key});

  @override
  ConsumerState<AirMouseView> createState() => _AirMouseViewState();
}

class _AirMouseViewState extends ConsumerState<AirMouseView> {
  late final AirMouseNotifier _airMouseNotifier;

  @override
  void initState() {
    super.initState();
    _airMouseNotifier = ref.read(airMouseProvider.notifier);
    if (kDebugMode) {
      print('[AirMouseView] initState called');
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _airMouseNotifier.sendModeEnabled();
    });
  }

  @override
  void dispose() {
    if (kDebugMode) {
      print('[AirMouseView] dispose - Sending AM_MODE enabled=false');
    }
    _airMouseNotifier.sendModeDisabled();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final airMouseState = ref.watch(airMouseProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context)!;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _airMouseNotifier.syncDeviceOrientation(isLandscape: isLandscape);
    });

    final bgColor = isDark ? Colors.black : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          Listener(
            onPointerDown: (_) => _airMouseNotifier.engageClutch(),
            onPointerUp: (_) => _airMouseNotifier.releaseClutch(),
            onPointerCancel: (_) => _airMouseNotifier.releaseClutch(),
            child: Container(
              color: Colors.transparent,
              width: double.infinity,
              height: double.infinity,
            ),
          ),

          Center(
            child: IgnorePointer(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    airMouseState.isClutchEngaged
                        ? Icons.pan_tool_rounded
                        : Icons.air_rounded,
                    size: 80,
                    color: airMouseState.isClutchEngaged
                        ? theme.colorScheme.primary
                        : (isDark ? Colors.white24 : Colors.black26),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    airMouseState.isClutchEngaged
                        ? loc.airMouseActive
                        : loc.touchToActivate,
                    style: TextStyle(
                      color: airMouseState.isClutchEngaged
                          ? theme.colorScheme.primary
                          : (isDark ? Colors.white38 : Colors.black38),
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    airMouseState.orientation.name,
                    style: TextStyle(
                      color: isDark ? Colors.white24 : Colors.black26,
                      fontSize: 12,
                    ),
                  ),
                  if (!airMouseState.isGyroscopeAvailable) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        loc.gyroNotAvailable,
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Top Left Status
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: StreamBuilder<NetworkConnectionState>(
                  stream: NetworkManager().connectionStateStream,
                  initialData: NetworkManager().currentState,
                  builder: (context, snapshot) {
                    final status = snapshot.data;
                    Color color = Colors.redAccent;
                    IconData picon = Icons.wifi_off_rounded;

                    if (status == NetworkConnectionState.connected) {
                      color = const Color(0xFF4CAF50);
                      picon = Icons.wifi_tethering_rounded;
                    } else if (status ==
                        NetworkConnectionState.waitingApproval) {
                      color = Colors.blueAccent;
                      picon = Icons.wifi_protected_setup_rounded;
                    } else if (status == NetworkConnectionState.discovering) {
                      color = Colors.orange;
                      picon = Icons.wifi_find_rounded;
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: bgColor.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? const Color(0x33000000)
                                : const Color(0x08000000),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(picon, color: color),
                        onPressed: () {
                          final host = NetworkManager().activeHost;
                          final msg = host != null
                              ? loc.connectedTo(host.hostName)
                              : loc.notConnected;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(msg),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Top Right Back
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? const Color(0x33000000)
                            : const Color(0x08000000),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: isDark ? Colors.white : Colors.black,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),
          ),

          // Bottom Left/Right Click Buttons
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: FilledButton.tonal(
                          onPressed: () {
                            AppHaptics.mediumImpact();
                            _airMouseNotifier.leftClick();
                          },
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(loc.leftClick),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SizedBox(
                        height: 56,
                        child: FilledButton.tonal(
                          onPressed: () {
                            AppHaptics.mediumImpact();
                            _airMouseNotifier.rightClick();
                          },
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(loc.rightClick),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
