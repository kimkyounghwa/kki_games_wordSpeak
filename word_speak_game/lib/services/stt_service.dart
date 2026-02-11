import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:flutter/foundation.dart';
import '../models/game_state.dart';

class SttService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;

  Future<bool> init() async {
    try {
      _isInitialized = await _speech.initialize(
        onError: (error) {
          debugPrint('STT error: ${error.errorMsg}');
          _isListening = false;
        },
        onStatus: (status) {
          debugPrint('STT status: $status');
          if (status == 'notListening' || status == 'done') {
            _isListening = false;
          }
        },
      );
      return _isInitialized;
    } catch (e) {
      debugPrint('STT init error: $e');
      _isInitialized = false;
      return false;
    }
  }

  Future<void> startListening({
    required GameLanguage language,
    required Function(String text) onResult,
  }) async {
    if (!_isInitialized) {
      final success = await init();
      if (!success) return;
    }

    if (_isListening) {
      await stopListening();
    }

    try {
      final localeId = language == GameLanguage.korean ? 'ko_KR' : 'en_US';
      _isListening = true;

      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          final recognizedText = result.recognizedWords;
          if (recognizedText.isNotEmpty) {
            onResult(recognizedText);
          }
        },
        localeId: localeId,
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.confirmation,
          cancelOnError: false,
          partialResults: true,
        ),
      );
    } catch (e) {
      debugPrint('STT listen error: $e');
      _isListening = false;
    }
  }

  Future<void> stopListening() async {
    try {
      _isListening = false;
      await _speech.stop();
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  void dispose() {
    _speech.stop();
    _speech.cancel();
  }
}
