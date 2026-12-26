// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get controllers => 'KONTROLCÜLER';

  @override
  String get settings => 'Ayarlar';

  @override
  String get deviceName => 'Cihaz Adı';

  @override
  String get trackpad => 'İzleme Dörtgeni';

  @override
  String get dimmer => 'Karartıcı';

  @override
  String get volume => 'Ses';

  @override
  String get media => 'Medya';

  @override
  String get gentlyMove => 'Yavaşça dokunun veya kaydırın';

  @override
  String get autoDimSync => 'Oto-Parlaklık Senkronu';

  @override
  String get maxPacketRate => 'Maksimum Paket Hızı (FPS)';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get aboutApp => 'Uygulama Hakkında';

  @override
  String get licenses => 'Lisanslar';

  @override
  String get privacyPolicy => 'Gizlilik Politikası';

  @override
  String get language => 'Dil';

  @override
  String get clipboardHistory => 'Pano Geçmişi';

  @override
  String get clipboardEmpty => 'Pano boş';

  @override
  String get copiedToDesktop => 'Masaüstüne gönderildi';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageRussian => 'Русский';

  @override
  String get reverseScroll => 'Kaydırmayı Tersine Çevir';

  @override
  String version(Object version) {
    return 'Sürüm: $version';
  }

  @override
  String get airMouse => 'Air Mouse';

  @override
  String get airMouseSensitivity => 'Air Mouse Hassasiyeti';

  @override
  String get lockScreen => 'Kilitle';

  @override
  String get powerOff => 'Kapat';

  @override
  String get reboot => 'Yeniden Başlat';

  @override
  String get widgets => 'Araçlar';

  @override
  String connectedTo(Object host) {
    return 'Bağlı: $host';
  }

  @override
  String get disconnect => 'Bağlantıyı Kes';

  @override
  String get forgetNetwork => 'Ağı Unut';

  @override
  String get waitingDesktopApproval => 'Masaüstünde Onay Bekleniyor...';

  @override
  String get waitingDesktopApprovalDetail =>
      'Masaüstü Kullanıcısından\nBağlantı Onayı Bekleniyor...';

  @override
  String get searchingNetwork => 'Ağ Aranıyor...';

  @override
  String get notConnected => 'Bağlı Değil';

  @override
  String get noHostsFound =>
      'Ağda cihaz bulunamadı.\nMasaüstü uygulamanızın açık olduğundan emin olun veya QR / IP ile bağlanın.';

  @override
  String get connect => 'Bağlan';

  @override
  String get cancel => 'İptal Et';

  @override
  String get scanQr => 'QR Tara';

  @override
  String get manualConnect => 'Manuel IP';

  @override
  String get ipAddress => 'IP Adresi';

  @override
  String get wsPort => 'WebSocket Portu';

  @override
  String get udpPort => 'UDP Veri Portu';

  @override
  String get invalidQr => 'Geçersiz MotionBridge QR kodu';

  @override
  String connectionRejected(Object reason) {
    return 'Bağlantı reddedildi: $reason';
  }

  @override
  String get airMouseActive => 'Air Mouse Aktif';

  @override
  String get touchToActivate => 'Aktifleştirmek için basılı tutun';

  @override
  String get gyroNotAvailable => 'Jiroskop kullanılamıyor';

  @override
  String get leftClick => 'Sol Tık';

  @override
  String get rightClick => 'Sağ Tık';

  @override
  String get sendText => 'Metin Gönder';

  @override
  String get typeTextHint => 'Masaüstüne yazılacak metni girin...';

  @override
  String get send => 'Gönder';

  @override
  String get mute => 'Sessiz';

  @override
  String get mutedLabel => 'SESSİZ';

  @override
  String get permissions => 'İzinler';

  @override
  String get microphonePermission => 'Mikrofon (Dikte)';

  @override
  String get cameraPermission => 'Kamera (QR Tarayıcı)';

  @override
  String get mediaAccessPermission => 'Medya ve Bildirim Erişimi';

  @override
  String get mediaAccessDescription =>
      'Çalan şarkı adı ve kapak görselini bilgisayara aktar';

  @override
  String get mediaAccessDialogTitle => 'Çalan Medya Paylaşılsın mı?';

  @override
  String get mediaAccessDialogBody =>
      'Bilgisayarınızda çalan şarkıyı ve albüm kapağını gösterebilmek için Android Bildirim Erişimi iznine ihtiyaç vardır.';

  @override
  String get grantPermission => 'İzin Ver';

  @override
  String get later => 'Daha Sonra';

  @override
  String get granted => 'Verildi';

  @override
  String get notGranted => 'İzin Gerekli';

  @override
  String get pressBackAgainToExit => 'Çıkmak için tekrar geri basın';

  @override
  String get nowPlaying => 'Çalıyor';
}
