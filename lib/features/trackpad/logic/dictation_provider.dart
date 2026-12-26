import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../settings/logic/settings_provider.dart';
import '../../../utils/network_manager.dart';
import '../../../utils/device_telemetry_service.dart';
import '../../../utils/dictation_channel.dart';

class DictationState {
  final bool isListening;
  final bool hasPermission;
  final String lastWords;
  final List<LocaleName> systemLocales;

  DictationState({
    this.isListening = false,
    this.hasPermission = false,
    this.lastWords = '',
    this.systemLocales = const [],
  });

  DictationState copyWith({
    bool? isListening,
    bool? hasPermission,
    String? lastWords,
    List<LocaleName>? systemLocales,
  }) {
    return DictationState(
      isListening: isListening ?? this.isListening,
      hasPermission: hasPermission ?? this.hasPermission,
      lastWords: lastWords ?? this.lastWords,
      systemLocales: systemLocales ?? this.systemLocales,
    );
  }
}

class DictationNotifier extends Notifier<DictationState> {
  final SpeechToText _speechToText = SpeechToText();
  StreamSubscription? _androidDictationSubscription;
  List<String> _sentWords = [];

  @override
  DictationState build() {
    _initSpeech();

    if (Platform.isAndroid) {
      _androidDictationSubscription = DictationChannel.listenEvents().listen((
        event,
      ) {
        final status = event['status'];
        if (status == 'partial') {
          final text = (event['text'] as String?) ?? '';
          state = state.copyWith(lastWords: text);
          DeviceTelemetryService.updateLiveInteraction(
            dictationText: text,
            pushNow: true,
          );
          _streamCompletedWords(text);
        } else if (status == 'final') {
          final text = (event['text'] as String?) ?? '';
          state = state.copyWith(lastWords: text, isListening: false);
          DeviceTelemetryService.updateLiveInteraction(
            dictationText: '',
            pushNow: true,
          );
          _flushFinalWords(text);
        } else if (status == 'error') {
          _sentWords = [];
          state = state.copyWith(isListening: false);
          DeviceTelemetryService.updateLiveInteraction(
            dictationText: '',
            pushNow: true,
          );
        }
      });
    }

    ref.onDispose(() {
      _androidDictationSubscription?.cancel();
    });

    return DictationState();
  }

  List<String> _tokenize(String text) {
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }

  /// Streams stabilized words (all words preceding the currently spoken trailing word).
  void _streamCompletedWords(String text) {
    final words = _tokenize(text);
    if (words.length <= 1) return;

    final completedCount = words.length - 1;
    if (completedCount > _sentWords.length) {
      final newChunk = words.sublist(_sentWords.length, completedCount).join(' ');
      if (newChunk.isNotEmpty) {
        NetworkManager().sendDictation(newChunk);
      }
      _sentWords = words.sublist(0, completedCount);
    }
  }

  void _flushFinalWords(String text) {
    final words = _tokenize(text);
    if (words.isNotEmpty) {
      if (words.length > _sentWords.length) {
        final remaining = words.sublist(_sentWords.length).join(' ');
        if (remaining.isNotEmpty) {
          NetworkManager().sendDictation(remaining);
        }
      } else if (_sentWords.isEmpty) {
        NetworkManager().sendDictation(text.trim());
      }
    }
    _sentWords = [];
  }

  Future<void> _initSpeech() async {
    bool hasPermission = false;

    if (Platform.isAndroid) {
      final status = await Permission.microphone.request();
      hasPermission = status.isGranted;
    } else {
      hasPermission = await _speechToText.initialize();
    }

    if (hasPermission) {
      List<LocaleName> locales = [];
      if (!Platform.isAndroid) {
        locales = await _speechToText.locales();
      }
      state = state.copyWith(
        hasPermission: hasPermission,
        systemLocales: locales,
      );
    } else {
      state = state.copyWith(hasPermission: false);
    }
  }

  Future<void> startListening() async {
    if (!state.hasPermission) {
      final status = await Permission.microphone.request();
      if (!status.isGranted) return;
      await _initSpeech();
      if (!state.hasPermission) return;
    }

    _sentWords = [];
    final localeId = ref.read(settingsProvider).languageCode;

    if (Platform.isAndroid) {
      final package = ref.read(settingsProvider).speechEnginePackage;
      final success = await DictationChannel.startDictation(
        package,
        localeId.isNotEmpty ? localeId : "en-US",
      );
      if (success) {
        state = state.copyWith(isListening: true, lastWords: '');
      }
    } else {
      await _speechToText.listen(
        onResult: (result) {
          state = state.copyWith(lastWords: result.recognizedWords);
          if (result.finalResult) {
            _flushFinalWords(result.recognizedWords);
            state = state.copyWith(isListening: false);
          } else {
            _streamCompletedWords(result.recognizedWords);
          }
        },
        localeId: localeId.isNotEmpty ? localeId : null,
        listenOptions: SpeechListenOptions(listenMode: ListenMode.dictation),
      );
      state = state.copyWith(isListening: true, lastWords: '');
    }
  }

  Future<void> stopListening() async {
    if (Platform.isAndroid) {
      await DictationChannel.stopDictation();
    } else {
      await _speechToText.stop();
    }
    state = state.copyWith(isListening: false);
  }

  void toggleListening() {
    if (state.isListening) {
      stopListening();
    } else {
      startListening();
    }
  }
}

final dictationProvider = NotifierProvider<DictationNotifier, DictationState>(
  () {
    return DictationNotifier();
  },
);
