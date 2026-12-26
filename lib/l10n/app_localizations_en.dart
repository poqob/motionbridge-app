// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get controllers => 'CONTROLLERS';

  @override
  String get settings => 'Settings';

  @override
  String get deviceName => 'Device Name';

  @override
  String get trackpad => 'Trackpad';

  @override
  String get dimmer => 'Dimmer';

  @override
  String get volume => 'Volume';

  @override
  String get media => 'Media';

  @override
  String get gentlyMove => 'Gently move or gesture';

  @override
  String get autoDimSync => 'Auto-Dim Sync';

  @override
  String get maxPacketRate => 'Max Packet Rate (FPS)';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get aboutApp => 'About App';

  @override
  String get licenses => 'Licenses';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get language => 'Language';

  @override
  String get clipboardHistory => 'Clipboard History';

  @override
  String get clipboardEmpty => 'Clipboard is empty';

  @override
  String get copiedToDesktop => 'Sent to desktop';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageRussian => 'Русский';

  @override
  String get reverseScroll => 'Reverse Scroll';

  @override
  String version(Object version) {
    return 'Version: $version';
  }

  @override
  String get airMouse => 'Air Mouse';

  @override
  String get airMouseSensitivity => 'Air Mouse Sensitivity';

  @override
  String get lockScreen => 'Lock';

  @override
  String get powerOff => 'Power off';

  @override
  String get reboot => 'Reboot';

  @override
  String get widgets => 'Widgets';

  @override
  String connectedTo(Object host) {
    return 'Connected: $host';
  }

  @override
  String get disconnect => 'Disconnect';

  @override
  String get forgetNetwork => 'Forget Host';

  @override
  String get waitingDesktopApproval => 'Waiting for Desktop Approval...';

  @override
  String get waitingDesktopApprovalDetail =>
      'Waiting for approval on\ndesktop application...';

  @override
  String get searchingNetwork => 'Searching Network...';

  @override
  String get notConnected => 'Not Connected';

  @override
  String get noHostsFound =>
      'No devices found on network.\nEnsure desktop app is running or connect via QR / IP.';

  @override
  String get connect => 'Connect';

  @override
  String get cancel => 'Cancel';

  @override
  String get scanQr => 'Scan QR';

  @override
  String get manualConnect => 'Manual IP';

  @override
  String get ipAddress => 'IP Address';

  @override
  String get wsPort => 'WebSocket Port';

  @override
  String get udpPort => 'UDP Data Port';

  @override
  String get invalidQr => 'Invalid MotionBridge QR code';

  @override
  String connectionRejected(Object reason) {
    return 'Connection rejected: $reason';
  }

  @override
  String get airMouseActive => 'Air Mouse Active';

  @override
  String get touchToActivate => 'Touch & hold to activate';

  @override
  String get gyroNotAvailable => 'Gyroscope not available';

  @override
  String get leftClick => 'Left Click';

  @override
  String get rightClick => 'Right Click';

  @override
  String get sendText => 'Send Text';

  @override
  String get typeTextHint => 'Type text to send to desktop...';

  @override
  String get send => 'Send';

  @override
  String get mute => 'Mute';

  @override
  String get mutedLabel => 'MUTED';

  @override
  String get permissions => 'Permissions';

  @override
  String get microphonePermission => 'Microphone (Dictation)';

  @override
  String get cameraPermission => 'Camera (QR Scanner)';

  @override
  String get mediaAccessPermission => 'Media & Notification Access';

  @override
  String get mediaAccessDescription =>
      'Share currently playing track and cover art with desktop';

  @override
  String get mediaAccessDialogTitle => 'Share Playing Media?';

  @override
  String get mediaAccessDialogBody =>
      'To display the currently playing song and cover art on your desktop, MotionBridge needs Android Notification Access permission.';

  @override
  String get grantPermission => 'Grant Permission';

  @override
  String get later => 'Later';

  @override
  String get granted => 'Granted';

  @override
  String get notGranted => 'Required';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get nowPlaying => 'Playing';
}
