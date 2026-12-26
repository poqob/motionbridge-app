import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('tr'),
  ];

  /// No description provided for @controllers.
  ///
  /// In en, this message translates to:
  /// **'CONTROLLERS'**
  String get controllers;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @deviceName.
  ///
  /// In en, this message translates to:
  /// **'Device Name'**
  String get deviceName;

  /// No description provided for @trackpad.
  ///
  /// In en, this message translates to:
  /// **'Trackpad'**
  String get trackpad;

  /// No description provided for @dimmer.
  ///
  /// In en, this message translates to:
  /// **'Dimmer'**
  String get dimmer;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @media.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get media;

  /// No description provided for @gentlyMove.
  ///
  /// In en, this message translates to:
  /// **'Gently move or gesture'**
  String get gentlyMove;

  /// No description provided for @autoDimSync.
  ///
  /// In en, this message translates to:
  /// **'Auto-Dim Sync'**
  String get autoDimSync;

  /// No description provided for @maxPacketRate.
  ///
  /// In en, this message translates to:
  /// **'Max Packet Rate (FPS)'**
  String get maxPacketRate;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get aboutApp;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @clipboardHistory.
  ///
  /// In en, this message translates to:
  /// **'Clipboard History'**
  String get clipboardHistory;

  /// No description provided for @clipboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Clipboard is empty'**
  String get clipboardEmpty;

  /// No description provided for @copiedToDesktop.
  ///
  /// In en, this message translates to:
  /// **'Sent to desktop'**
  String get copiedToDesktop;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @languageRussian.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get languageRussian;

  /// No description provided for @reverseScroll.
  ///
  /// In en, this message translates to:
  /// **'Reverse Scroll'**
  String get reverseScroll;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version: {version}'**
  String version(Object version);

  /// No description provided for @airMouse.
  ///
  /// In en, this message translates to:
  /// **'Air Mouse'**
  String get airMouse;

  /// No description provided for @airMouseSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Air Mouse Sensitivity'**
  String get airMouseSensitivity;

  /// No description provided for @lockScreen.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lockScreen;

  /// No description provided for @powerOff.
  ///
  /// In en, this message translates to:
  /// **'Power off'**
  String get powerOff;

  /// No description provided for @reboot.
  ///
  /// In en, this message translates to:
  /// **'Reboot'**
  String get reboot;

  /// No description provided for @widgets.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get widgets;

  /// No description provided for @connectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected: {host}'**
  String connectedTo(Object host);

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @forgetNetwork.
  ///
  /// In en, this message translates to:
  /// **'Forget Host'**
  String get forgetNetwork;

  /// No description provided for @waitingDesktopApproval.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Desktop Approval...'**
  String get waitingDesktopApproval;

  /// No description provided for @waitingDesktopApprovalDetail.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval on\ndesktop application...'**
  String get waitingDesktopApprovalDetail;

  /// No description provided for @searchingNetwork.
  ///
  /// In en, this message translates to:
  /// **'Searching Network...'**
  String get searchingNetwork;

  /// No description provided for @notConnected.
  ///
  /// In en, this message translates to:
  /// **'Not Connected'**
  String get notConnected;

  /// No description provided for @noHostsFound.
  ///
  /// In en, this message translates to:
  /// **'No devices found on network.\nEnsure desktop app is running or connect via QR / IP.'**
  String get noHostsFound;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @scanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR'**
  String get scanQr;

  /// No description provided for @manualConnect.
  ///
  /// In en, this message translates to:
  /// **'Manual IP'**
  String get manualConnect;

  /// No description provided for @ipAddress.
  ///
  /// In en, this message translates to:
  /// **'IP Address'**
  String get ipAddress;

  /// No description provided for @wsPort.
  ///
  /// In en, this message translates to:
  /// **'WebSocket Port'**
  String get wsPort;

  /// No description provided for @udpPort.
  ///
  /// In en, this message translates to:
  /// **'UDP Data Port'**
  String get udpPort;

  /// No description provided for @invalidQr.
  ///
  /// In en, this message translates to:
  /// **'Invalid MotionBridge QR code'**
  String get invalidQr;

  /// No description provided for @connectionRejected.
  ///
  /// In en, this message translates to:
  /// **'Connection rejected: {reason}'**
  String connectionRejected(Object reason);

  /// No description provided for @airMouseActive.
  ///
  /// In en, this message translates to:
  /// **'Air Mouse Active'**
  String get airMouseActive;

  /// No description provided for @touchToActivate.
  ///
  /// In en, this message translates to:
  /// **'Touch & hold to activate'**
  String get touchToActivate;

  /// No description provided for @gyroNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Gyroscope not available'**
  String get gyroNotAvailable;

  /// No description provided for @leftClick.
  ///
  /// In en, this message translates to:
  /// **'Left Click'**
  String get leftClick;

  /// No description provided for @rightClick.
  ///
  /// In en, this message translates to:
  /// **'Right Click'**
  String get rightClick;

  /// No description provided for @sendText.
  ///
  /// In en, this message translates to:
  /// **'Send Text'**
  String get sendText;

  /// No description provided for @typeTextHint.
  ///
  /// In en, this message translates to:
  /// **'Type text to send to desktop...'**
  String get typeTextHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @mute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// No description provided for @mutedLabel.
  ///
  /// In en, this message translates to:
  /// **'MUTED'**
  String get mutedLabel;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @microphonePermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone (Dictation)'**
  String get microphonePermission;

  /// No description provided for @cameraPermission.
  ///
  /// In en, this message translates to:
  /// **'Camera (QR Scanner)'**
  String get cameraPermission;

  /// No description provided for @mediaAccessPermission.
  ///
  /// In en, this message translates to:
  /// **'Media & Notification Access'**
  String get mediaAccessPermission;

  /// No description provided for @mediaAccessDescription.
  ///
  /// In en, this message translates to:
  /// **'Share currently playing track and cover art with desktop'**
  String get mediaAccessDescription;

  /// No description provided for @mediaAccessDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Playing Media?'**
  String get mediaAccessDialogTitle;

  /// No description provided for @mediaAccessDialogBody.
  ///
  /// In en, this message translates to:
  /// **'To display the currently playing song and cover art on your desktop, MotionBridge needs Android Notification Access permission.'**
  String get mediaAccessDialogBody;

  /// No description provided for @grantPermission.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get grantPermission;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @granted.
  ///
  /// In en, this message translates to:
  /// **'Granted'**
  String get granted;

  /// No description provided for @notGranted.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get notGranted;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get nowPlaying;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
