import 'dart:async';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/device_telemetry_service.dart';
import 'utils/network_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motion_bridge/l10n/app_localizations.dart';
import 'constants/app_theme.dart';
import 'features/discovery/ui/qr_scanner_view.dart';
import 'features/trackpad/ui/trackpad_view.dart';
import 'features/dimmer/ui/dimmer_view.dart';
import 'features/settings/logic/settings_provider.dart';
import 'features/settings/ui/settings_view.dart';
import 'features/dimmer/ui/dimmer_slider.dart';
import 'features/volume/ui/volume_slider.dart';
import 'features/media/logic/media_provider.dart';
import 'features/media/ui/media_card.dart';
import 'features/widgets/ui/widgets_section.dart';
import 'features/air_mouse/logic/air_mouse_provider.dart';
import 'features/air_mouse/ui/air_mouse_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const ProviderScope(child: MotionBridgeApp()));
}

class MotionBridgeApp extends ConsumerWidget {
  const MotionBridgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'MotionBridge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settingsState.themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: settingsState.languageCode.isEmpty
          ? null
          : Locale(settingsState.languageCode),
      home: const MotionScreen(),
    );
  }
}

class MotionScreen extends ConsumerStatefulWidget {
  const MotionScreen({super.key});

  @override
  ConsumerState<MotionScreen> createState() => _MotionScreenState();
}

class _MotionScreenState extends ConsumerState<MotionScreen>
    with WidgetsBindingObserver {
  bool _showLandscapeDimmer = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  StreamSubscription<String>? _errorSub;
  Timer? _telemetryTimer;
  DateTime? _lastBackPressTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _errorSub = NetworkManager().errorStream.listen((reason) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.connectionRejected(reason)),
          backgroundColor: Colors.redAccent,
        ),
      );
    });
    _telemetryTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(DeviceTelemetryService.pushTelemetryNow());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybePromptMediaAccess());
    });
  }

  Future<void> _maybePromptMediaAccess() async {
    if (!Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    final prompted = prefs.getBool('media_permission_prompted') ?? false;
    if (prompted) return;

    final granted = await DeviceTelemetryService.isMediaAccessGranted();
    await prefs.setBool('media_permission_prompted', true);
    if (granted || !mounted) return;

    final loc = AppLocalizations.of(context)!;
    final accept = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.mediaAccessDialogTitle),
        content: Text(loc.mediaAccessDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(loc.later),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(loc.grantPermission),
          ),
        ],
      ),
    );
    if (accept == true) {
      await DeviceTelemetryService.openNotificationListenerSettings();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(DeviceTelemetryService.pushTelemetryNow());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _telemetryTimer?.cancel();
    _errorSub?.cancel();
    super.dispose();
  }

  void _showDeviceDiscovery(BuildContext context) {
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      _scaffoldKey.currentState?.openDrawer();
    } else {
      final theme = Theme.of(context);
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withAlpha(240),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: const _DeviceDiscoveryContent(),
          );
        },
      );
    }
  }

  void _showControlHubSheet(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.22,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Row 1 (Top): 2x2 Action Dock + Full-height Clipboard
                  SizedBox(
                    height: 188,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Consumer(
                            builder: (context, ref, _) {
                              final isAirMouseOn = ref
                                  .watch(airMouseProvider)
                                  .isClutchEngaged;
                              return Column(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _DockActionTile(
                                            icon: Icons.air_rounded,
                                            label: loc.airMouse,
                                            active: isAirMouseOn,
                                            onTap: () async {
                                              final notifier = ref.read(
                                                airMouseProvider.notifier,
                                              );
                                              if (isAirMouseOn) {
                                                notifier.releaseClutch();
                                                notifier.sendModeDisabled();
                                              } else {
                                                await notifier
                                                    .syncDeviceOrientation(
                                                      isLandscape: false,
                                                    );
                                                notifier.sendModeEnabled();
                                                notifier.engageClutch();
                                              }
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _DockActionTile(
                                            icon: Icons.lock_rounded,
                                            label: loc.lockScreen,
                                            onTap: () => NetworkManager()
                                                .sendLockScreen(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _DockActionTile(
                                            icon: Icons.restart_alt_rounded,
                                            label: loc.reboot,
                                            onTap: () =>
                                                NetworkManager().sendReboot(),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _DockActionTile(
                                            icon: Icons
                                                .power_settings_new_rounded,
                                            label: loc.powerOff,
                                            destructive: true,
                                            onTap: () =>
                                                NetworkManager().sendPowerOff(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          flex: 6,
                          child: _ClipboardViewer(compact: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Row 2 (Middle): Sleek Media Box
                  Consumer(
                    builder: (context, ref, _) {
                      final desktopMedia = ref.watch(desktopMediaProvider);
                      final hasMedia =
                          desktopMedia.isActive &&
                          desktopMedia.title.isNotEmpty;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            if (hasMedia && desktopMedia.artworkBytes != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  desktopMedia.artworkBytes!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.music_note_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasMedia && desktopMedia.isPlaying)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF30D158),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          loc.nowPlaying,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontSize: 10,
                                                color: const Color(0xFF30D158),
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  Text(
                                    hasMedia ? desktopMedia.title : loc.media,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (hasMedia &&
                                      desktopMedia.artist != null &&
                                      desktopMedia.artist!.isNotEmpty)
                                    Text(
                                      desktopMedia.artist!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  iconSize: 24,
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.skip_previous_rounded),
                                  onPressed: () => mediaController.previous(),
                                ),
                                IconButton(
                                  iconSize: 30,
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    hasMedia && desktopMedia.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  onPressed: () {
                                    if (hasMedia && desktopMedia.isPlaying) {
                                      mediaController.pause();
                                    } else {
                                      mediaController.play();
                                    }
                                  },
                                ),
                                IconButton(
                                  iconSize: 24,
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.skip_next_rounded),
                                  onPressed: () => mediaController.next(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),

                  // Row 3 (Bottom): 3 Utility Buttons on Left + Wide Horizontal Sliders on Right
                  SizedBox(
                    height: 142,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 52,
                          child: Consumer(
                            builder: (context, ref, _) {
                              final isAutoDim = ref
                                  .watch(dimmerProvider)
                                  .isAuto;
                              return Column(
                                children: [
                                  Expanded(
                                    child: Material(
                                      color: isAutoDim
                                          ? theme.colorScheme.primaryContainer
                                          : theme
                                                .colorScheme
                                                .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(16),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => ref
                                            .read(dimmerProvider.notifier)
                                            .toggleAuto(!isAutoDim),
                                        child: Center(
                                          child: Icon(
                                            Icons.brightness_auto_rounded,
                                            size: 20,
                                            color: isAutoDim
                                                ? theme
                                                      .colorScheme
                                                      .onPrimaryContainer
                                                : theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: Material(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(16),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const AirMouseView(),
                                            ),
                                          );
                                        },
                                        child: const Center(
                                          child: Icon(
                                            Icons.open_in_full_rounded,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: Material(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(16),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () {
                                          Navigator.pop(ctx);
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const SettingsView(),
                                            ),
                                          );
                                        },
                                        child: const Center(
                                          child: Icon(
                                            Icons.settings_rounded,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: const [
                              DimmerSlider(
                                width: double.infinity,
                                height: 65,
                                axis: Axis.horizontal,
                              ),
                              SizedBox(height: 12),
                              VolumeSlider(
                                width: double.infinity,
                                height: 65,
                                axis: Axis.horizontal,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dimmerProvider, (p, n) {});
    ref.listen(desktopMediaProvider, (p, n) {});

    ref.listen(settingsProvider, (prev, next) {
      if (next.deviceName.isNotEmpty) {
        NetworkManager().deviceName = next.deviceName;
      }
      if (next.deviceId.isNotEmpty) {
        NetworkManager().deviceId = next.deviceId;
      }
      if (next.deviceName.isNotEmpty && next.deviceId.isNotEmpty) {
        NetworkManager().startDiscovery(
          name: next.deviceName,
          id: next.deviceId,
        );
      }
    });

    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;

    final bool isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (_scaffoldKey.currentState?.isDrawerOpen == true) {
          _scaffoldKey.currentState?.closeDrawer();
          return;
        }
        if (isLandscape && _showLandscapeDimmer) {
          setState(() {
            _showLandscapeDimmer = false;
          });
          return;
        }

        final now = DateTime.now();
        if (_lastBackPressTime != null &&
            now.difference(_lastBackPressTime!) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }

        _lastBackPressTime = now;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(loc.pressBackAgainToExit),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          );
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: isLandscape
            ? const Drawer(child: SafeArea(child: _DeviceDiscoveryContent()))
            : null,
        body: Stack(
          children: [
            const TrackpadView(),

            // Floating Control Center Overlay for Landscape (blocks Trackpad & Mic FAB underneath)
            if (isLandscape)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !_showLandscapeDimmer,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    opacity: _showLandscapeDimmer ? 1.0 : 0.0,
                    child: Stack(
                      children: [
                        // Modal scrim blocking touches to Trackpad & Mic FAB behind menu
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() {
                              _showLandscapeDimmer = false;
                            });
                          },
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.35),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 84, 16),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                reverse: true,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 240,
                                      child: _ClipboardViewer(),
                                    ),
                                    const SizedBox(width: 14),
                                    const WidgetsSection(),
                                    const SizedBox(width: 14),
                                    const MediaCard(),
                                    const SizedBox(width: 14),
                                    DimmerSlider(
                                      width: 84,
                                      height:
                                          MediaQuery.of(context).size.height *
                                          0.72,
                                    ),
                                    const SizedBox(width: 14),
                                    VolumeSlider(
                                      width: 60,
                                      height:
                                          MediaQuery.of(context).size.height *
                                          0.72,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

          // Top Left Device Discovery Button
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: StreamBuilder<NetworkConnectionState>(
                  stream: NetworkManager().connectionStateStream,
                  initialData: NetworkConnectionState.disconnected,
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
                        color: theme.colorScheme.surface,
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
                        onPressed: () => _showDeviceDiscovery(context),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Top Right Menu Button
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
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
                    icon: Icon(
                      isLandscape && _showLandscapeDimmer
                          ? Icons.close_rounded
                          : Icons.menu_rounded,
                    ),
                    color: theme.colorScheme.onSurface,
                    onPressed: () {
                      if (isLandscape) {
                        setState(() {
                          _showLandscapeDimmer = !_showLandscapeDimmer;
                        });
                      } else {
                        _showControlHubSheet(context);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _DeviceDiscoveryContent extends StatefulWidget {
  const _DeviceDiscoveryContent();

  @override
  State<_DeviceDiscoveryContent> createState() =>
      _DeviceDiscoveryContentState();
}

class _DeviceDiscoveryContentState extends State<_DeviceDiscoveryContent> {
  Future<void> _showManualConnectDialog(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final ipCtrl = TextEditingController();
    final wsCtrl = TextEditingController(text: '44445');
    final udpCtrl = TextEditingController(text: '44444');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.manualConnect),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipCtrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: loc.ipAddress,
                hintText: '192.168.1.42',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: wsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: loc.wsPort),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: udpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: loc.udpPort),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(loc.connect),
          ),
        ],
      ),
    );

    if (confirmed == true && ipCtrl.text.trim().isNotEmpty) {
      await NetworkManager().connectManual(
        ip: ipCtrl.text.trim(),
        wsPort: int.tryParse(wsCtrl.text.trim()) ?? 44445,
        dataPort: int.tryParse(udpCtrl.text.trim()) ?? 44444,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    return StreamBuilder<NetworkConnectionState>(
      stream: NetworkManager().connectionStateStream,
      initialData: NetworkManager().currentState,
      builder: (context, snapshot) {
        final status = snapshot.data ?? NetworkConnectionState.disconnected;
        final activeHost = NetworkManager().activeHost;

        if (status == NetworkConnectionState.connected && activeHost != null) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.wifi_tethering_rounded,
                    color: Color(0xFF4CAF50),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      loc.connectedTo(activeHost.hostName),
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontSize: 16,
                        color: const Color(0xFF4CAF50),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                activeHost.ip,
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      NetworkManager().disconnect();
                      if (Scaffold.maybeOf(context)?.isDrawerOpen == true) {
                        Navigator.of(context).pop();
                      } else if (ModalRoute.of(context)?.isCurrent != true) {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.link_off),
                    label: Text(loc.disconnect),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      NetworkManager().unpairHost();
                      if (Scaffold.maybeOf(context)?.isDrawerOpen == true) {
                        Navigator.of(context).pop();
                      } else if (ModalRoute.of(context)?.isCurrent != true) {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.delete_forever),
                    label: Text(loc.forgetNetwork),
                  ),
                ],
              ),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.wifi_find_rounded,
                  color: status == NetworkConnectionState.waitingApproval
                      ? Colors.blueAccent
                      : (status == NetworkConnectionState.disconnected
                            ? Colors.red
                            : Colors.orange),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    status == NetworkConnectionState.waitingApproval
                        ? loc.waitingDesktopApproval
                        : (status == NetworkConnectionState.disconnected
                              ? loc.notConnected
                              : loc.searchingNetwork),
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontSize: 16,
                      color: status == NetworkConnectionState.waitingApproval
                          ? Colors.blueAccent
                          : (status == NetworkConnectionState.disconnected
                                ? Colors.red
                                : Colors.orange),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Expanded(
              child: status == NetworkConnectionState.waitingApproval
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 24),
                          Text(
                            loc.waitingDesktopApprovalDetail,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                            onPressed: () {
                              NetworkManager().disconnect();
                            },
                            icon: const Icon(Icons.close),
                            label: Text(loc.cancel),
                          ),
                        ],
                      ),
                    )
                  : StreamBuilder<List<DiscoveredHost>>(
                      stream: NetworkManager().discoveredHostsStream,
                      initialData: NetworkManager().discoveredHosts,
                      builder: (context, snapshot) {
                        final hosts = snapshot.data ?? [];
                        if (hosts.isEmpty) {
                          return Center(
                            child: Text(
                              loc.noHostsFound,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.grey,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: hosts.length,
                          itemBuilder: (context, index) {
                            final host = hosts[index];
                            return ListTile(
                              leading: const Icon(
                                Icons.computer_rounded,
                                size: 32,
                              ),
                              title: Text(
                                host.hostName,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(host.ip),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              trailing: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.link, size: 18),
                                label: Text(loc.connect),
                                onPressed: () {
                                  NetworkManager().connectToHost(host);
                                },
                              ),
                              onTap: () {
                                NetworkManager().connectToHost(host);
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
            if (status != NetworkConnectionState.waitingApproval) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const QrScannerView(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: Text(loc.scanQr),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showManualConnectDialog(context),
                      icon: const Icon(Icons.edit_location_alt_rounded, size: 18),
                      label: Text(loc.manualConnect),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DockActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool destructive;

  const _DockActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color bgColor;
    final Color fgColor;

    if (active) {
      bgColor = theme.colorScheme.primaryContainer;
      fgColor = theme.colorScheme.onPrimaryContainer;
    } else if (destructive) {
      bgColor = theme.colorScheme.errorContainer;
      fgColor = theme.colorScheme.onErrorContainer;
    } else {
      bgColor = theme.colorScheme.surfaceContainerHighest;
      fgColor = theme.colorScheme.onSurfaceVariant;
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: fgColor),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClipboardViewer extends StatefulWidget {
  final bool compact;

  const _ClipboardViewer({this.compact = false});

  @override
  State<_ClipboardViewer> createState() => _ClipboardViewerState();
}

class _ClipboardViewerState extends State<_ClipboardViewer>
    with WidgetsBindingObserver {
  final List<String> _history = [];
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkClipboard();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClipboard();
    }
  }

  Future<void> _checkClipboard() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final clipData = await Clipboard.getData(Clipboard.kTextPlain);
      final text = clipData?.text?.trim();
      if (text != null && text.isNotEmpty) {
        setState(() {
          if (_history.isEmpty || _history.first != text) {
            _history.removeWhere((item) => item == text);
            _history.insert(0, text);
          }
        });
      }
    } catch (_) {
      // Ignored
    } finally {
      _isChecking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(widget.compact ? 20 : 24),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.3),
        ),
      ),
      padding: EdgeInsets.all(widget.compact ? 10 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.content_paste_rounded,
                size: widget.compact ? 16 : 22,
                color: theme.colorScheme.secondary,
              ),
              SizedBox(width: widget.compact ? 6 : 8),
              Expanded(
                child: Text(
                  loc.clipboardHistory,
                  style: (widget.compact
                          ? theme.textTheme.labelMedium
                          : theme.textTheme.titleMedium)
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.secondary,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.refresh_rounded,
                  size: widget.compact ? 16 : 20,
                  color: theme.colorScheme.secondary,
                ),
                onPressed: _checkClipboard,
                tooltip: "Yenile",
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          SizedBox(height: widget.compact ? 8 : 16),
          Expanded(
            child: _history.isEmpty
                ? Center(
                    child: Text(
                      loc.clipboardEmpty,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _history.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final itemText = _history[index];
                      return Material(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            NetworkManager().sendPacket({
                              't': 'CLIP',
                              'text': itemText,
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(loc.copiedToDesktop),
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              itemText,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
