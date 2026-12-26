import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:motion_bridge/l10n/app_localizations.dart';
import 'package:motion_bridge/utils/device_telemetry_service.dart';
import '../logic/settings_provider.dart';
import 'speech_engine_selector.dart';
import 'trackpad_background_selector.dart';
import 'about_view.dart';
import '../../air_mouse/logic/air_mouse_provider.dart';
import '../../air_mouse/ui/air_mouse_view.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView>
    with WidgetsBindingObserver {
  bool _micGranted = false;
  bool _cameraGranted = false;
  bool _mediaAccessGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    try {
      final mic = await Permission.microphone.isGranted;
      final cam = await Permission.camera.isGranted;
      final media = await DeviceTelemetryService.isMediaAccessGranted();
      if (!mounted) return;
      setState(() {
        _micGranted = mic;
        _cameraGranted = cam;
        _mediaAccessGranted = media;
      });
    } catch (_) {}
  }

  Widget _permissionStatusChip(
    BuildContext context,
    bool granted,
    AppLocalizations loc,
  ) {
    final color = granted ? const Color(0xFF30D158) : Colors.amber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        granted ? loc.granted : loc.notGranted,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
        title: Text(
          loc.settings,
          style: theme.textTheme.displayMedium?.copyWith(fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final version = snapshot.hasData ? snapshot.data!.version : '1.0.0';
          return ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              // Device Name Section
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.deviceName,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  state.deviceName,
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.edit_rounded),
                onTap: () async {
                  final controller = TextEditingController(
                    text: state.deviceName,
                  );
                  final newName = await showDialog<String>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: theme.colorScheme.surface,
                      title: Text(loc.deviceName),
                      content: TextField(
                        controller: controller,
                        autofocus: true,
                        decoration: InputDecoration(hintText: loc.deviceName),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(
                            MaterialLocalizations.of(context).cancelButtonLabel,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(ctx, controller.text.trim()),
                          child: Text(
                            MaterialLocalizations.of(context).saveButtonLabel,
                          ),
                        ),
                      ],
                    ),
                  );
                  if (newName != null && newName.isNotEmpty) {
                    notifier.setDeviceName(newName);
                  }
                },
              ),
              const SizedBox(height: 16),

              // Packet Rate Section
              Text(
                loc.maxPacketRate,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 30, label: Text('30')),
                  ButtonSegment(value: 45, label: Text('45')),
                  ButtonSegment(value: 60, label: Text('60')),
                  ButtonSegment(value: 120, label: Text('120')),
                ],
                selected: {state.maxFps},
                onSelectionChanged: (Set<int> newSelection) {
                  notifier.setFps(newSelection.first);
                },
              ),
              const SizedBox(height: 32),

              // Theme Section
              Text(
                loc.theme,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(loc.themeSystem),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(loc.themeLight),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(loc.themeDark),
                  ),
                ],
                selected: {state.themeMode},
                onSelectionChanged: (Set<ThemeMode> newSelection) {
                  notifier.setThemeMode(newSelection.first);
                },
              ),
              const SizedBox(height: 32),

              // Language Section
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.language,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  state.languageCode == 'en'
                      ? loc.languageEnglish
                      : state.languageCode == 'tr'
                      ? loc.languageTurkish
                      : state.languageCode == 'ru'
                      ? loc.languageRussian
                      : loc.languageSystem,
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.language_rounded),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: theme.colorScheme.surface,
                    builder: (ctx) {
                      return SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              title: Text(loc.languageSystem),
                              onTap: () {
                                notifier.setLanguageCode('');
                                Navigator.pop(ctx);
                              },
                            ),
                            ListTile(
                              title: Text(loc.languageEnglish),
                              onTap: () {
                                notifier.setLanguageCode('en');
                                Navigator.pop(ctx);
                              },
                            ),
                            ListTile(
                              title: Text(loc.languageTurkish),
                              onTap: () {
                                notifier.setLanguageCode('tr');
                                Navigator.pop(ctx);
                              },
                            ),
                            ListTile(
                              title: Text(loc.languageRussian),
                              onTap: () {
                                notifier.setLanguageCode('ru');
                                Navigator.pop(ctx);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 16),
              const SpeechEngineSelector(),

              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                loc.permissions,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mic_rounded),
                title: Text(
                  loc.microphonePermission,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                trailing: _permissionStatusChip(context, _micGranted, loc),
                onTap: () async {
                  final status = await Permission.microphone.request();
                  if (status.isPermanentlyDenied) {
                    await openAppSettings();
                  }
                  await _refreshPermissions();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.camera_alt_rounded),
                title: Text(
                  loc.cameraPermission,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                trailing: _permissionStatusChip(context, _cameraGranted, loc),
                onTap: () async {
                  final status = await Permission.camera.request();
                  if (status.isPermanentlyDenied) {
                    await openAppSettings();
                  }
                  await _refreshPermissions();
                },
              ),
              if (Platform.isAndroid)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.music_note_rounded),
                  title: Text(
                    loc.mediaAccessPermission,
                    style: TextStyle(color: theme.colorScheme.onSurface),
                  ),
                  subtitle: Text(
                    loc.mediaAccessDescription,
                    style: theme.textTheme.bodyMedium,
                  ),
                  trailing: _permissionStatusChip(
                    context,
                    _mediaAccessGranted,
                    loc,
                  ),
                  onTap: () async {
                    await DeviceTelemetryService.openNotificationListenerSettings();
                  },
                ),

              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.reverseScroll,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                value: state.reverseScroll,
                onChanged: (val) {
                  notifier.setReverseScroll(val);
                },
              ),

              const SizedBox(height: 16),
              const TrackpadBackgroundSelector(),

              const SizedBox(height: 32),
              const Divider(),

              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.air_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                title: Text(
                  loc.airMouse,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Open Air Mouse controller',
                  style: theme.textTheme.bodyMedium,
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AirMouseView(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),
              Text(
                loc.airMouseSensitivity,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.speed_rounded, size: 20),
                  Expanded(
                    child: Slider(
                      value: state.airMouseSensitivity,
                      min: 0.1,
                      max: 3.0,
                      divisions: 29,
                      label: state.airMouseSensitivity.toStringAsFixed(1),
                      onChanged: (value) {
                        notifier.setAirMouseSensitivity(value);
                        ref
                            .read(airMouseProvider.notifier)
                            .sendSensitivity(value);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      state.airMouseSensitivity.toStringAsFixed(1),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 48),
              const Divider(),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.aboutApp,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                trailing: const Icon(Icons.info_outline),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AboutView()),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.licenses,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                trailing: const Icon(Icons.policy_outlined),
                onTap: () {
                  showLicensePage(
                    context: context,
                    applicationName: 'MotionBridge',
                    applicationVersion: version,
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  loc.privacyPolicy,
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
                trailing: const Icon(Icons.privacy_tip_outlined),
                onTap: () {
                  // Şimdilik yönlendirme yok
                },
              ),

              const SizedBox(height: 48),
              Center(
                child: Text(
                  loc.version(version),
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
