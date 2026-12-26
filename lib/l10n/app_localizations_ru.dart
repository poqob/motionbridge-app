// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get controllers => 'КОНТРОЛЛЕРЫ';

  @override
  String get settings => 'Настройки';

  @override
  String get deviceName => 'Имя устройства';

  @override
  String get trackpad => 'Трекпад';

  @override
  String get dimmer => 'Диммер';

  @override
  String get volume => 'Звук';

  @override
  String get media => 'Медиа';

  @override
  String get gentlyMove => 'Аккуратно двигайте или используйте жесты';

  @override
  String get autoDimSync => 'Авто-яркость';

  @override
  String get maxPacketRate => 'Макс. частота пакетов (FPS)';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Темная';

  @override
  String get aboutApp => 'О приложении';

  @override
  String get licenses => 'Лицензии';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get language => 'Язык';

  @override
  String get clipboardHistory => 'История буфера обмена';

  @override
  String get clipboardEmpty => 'Буфер обмена пуст';

  @override
  String get copiedToDesktop => 'Отправлено на рабочий стол';

  @override
  String get languageSystem => 'Система';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String get languageRussian => 'Русский';

  @override
  String get reverseScroll => 'Обратная прокрутка';

  @override
  String version(Object version) {
    return 'Версия: $version';
  }

  @override
  String get airMouse => 'Air Mouse';

  @override
  String get airMouseSensitivity => 'Чувствительность Air Mouse';

  @override
  String get lockScreen => 'Блокировка';

  @override
  String get powerOff => 'Выключение';

  @override
  String get reboot => 'Перезагрузка';

  @override
  String get widgets => 'Виджеты';

  @override
  String connectedTo(Object host) {
    return 'Подключено: $host';
  }

  @override
  String get disconnect => 'Отключить';

  @override
  String get forgetNetwork => 'Забыть ПК';

  @override
  String get waitingDesktopApproval => 'Ожидание подтверждения на ПК...';

  @override
  String get waitingDesktopApprovalDetail =>
      'Подтвердите подключение\nна рабочем столе...';

  @override
  String get searchingNetwork => 'Поиск в сети...';

  @override
  String get notConnected => 'Не подключено';

  @override
  String get noHostsFound =>
      'Устройства не найдены.\nУбедитесь, что сервер запущен, или подключитесь по QR / IP.';

  @override
  String get connect => 'Подключить';

  @override
  String get cancel => 'Отмена';

  @override
  String get scanQr => 'QR-код';

  @override
  String get manualConnect => 'Вручную IP';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get wsPort => 'Порт WebSocket';

  @override
  String get udpPort => 'UDP порт';

  @override
  String get invalidQr => 'Неверный QR-код MotionBridge';

  @override
  String connectionRejected(Object reason) {
    return 'Подключение отклонено: $reason';
  }

  @override
  String get airMouseActive => 'Air Mouse активен';

  @override
  String get touchToActivate => 'Коснитесь и удерживайте';

  @override
  String get gyroNotAvailable => 'Гироскоп недоступен';

  @override
  String get leftClick => 'ЛКМ';

  @override
  String get rightClick => 'ПКМ';

  @override
  String get sendText => 'Отправить текст';

  @override
  String get typeTextHint => 'Введите текст для ПК...';

  @override
  String get send => 'Отправить';

  @override
  String get mute => 'Без звука';

  @override
  String get mutedLabel => 'БЕЗ ЗВУКА';

  @override
  String get permissions => 'Разрешения';

  @override
  String get microphonePermission => 'Микрофон (Диктовка)';

  @override
  String get cameraPermission => 'Камера (QR-сканер)';

  @override
  String get mediaAccessPermission => 'Доступ к медиа и уведомлениям';

  @override
  String get mediaAccessDescription =>
      'Передача текущего трека и обложки на ПК';

  @override
  String get mediaAccessDialogTitle => 'Делиться данными о медиа?';

  @override
  String get mediaAccessDialogBody =>
      'Чтобы показывать текущий трек и обложку на ПК, MotionBridge требуется доступ к уведомлениям Android.';

  @override
  String get grantPermission => 'Разрешить';

  @override
  String get later => 'Позже';

  @override
  String get granted => 'Разрешено';

  @override
  String get notGranted => 'Требуется';

  @override
  String get pressBackAgainToExit => 'Нажмите «Назад» ещё раз для выхода';

  @override
  String get nowPlaying => 'Играет';
}
