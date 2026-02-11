import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/game_state.dart';

class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init(GameLanguage language) async {
    try {
      if (kIsWeb) {
        await _flutterTts.awaitSpeakCompletion(true);
      }

      await _setLanguage(language);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      _isInitialized = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
      _isInitialized = false;
    }
  }

  Future<void> _setLanguage(GameLanguage language) async {
    final locale = language == GameLanguage.korean ? 'ko-KR' : 'en-US';
    await _flutterTts.setLanguage(locale);
  }

  Future<void> setLanguage(GameLanguage language) async {
    await _setLanguage(language);
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) return;
    try {
      await _flutterTts.stop();
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> speakWordPrompt(String word, GameLanguage language) async {
    final prompt = language == GameLanguage.korean
        ? '단어를 말해 보세요. $word'
        : 'Say the word. $word';
    await speak(prompt);
  }

  Future<void> speakSuccess(GameLanguage language) async {
    final msg = language == GameLanguage.korean ? '정확합니다! 클리어!' : 'Correct! Cleared!';
    await speak(msg);
  }

  Future<void> speakFail(GameLanguage language) async {
    final msg = language == GameLanguage.korean
        ? '다시 한 번 말해 보세요.'
        : 'Try again.';
    await speak(msg);
  }

  Future<void> speakTimeout(GameLanguage language) async {
    final msg = language == GameLanguage.korean
        ? '시간이 초과되었습니다.'
        : "Time's up.";
    await speak(msg);
  }

  Future<void> speakCombo(GameLanguage language) async {
    final msg = language == GameLanguage.korean ? '연속 성공입니다!' : 'Great job!';
    await speak(msg);
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      debugPrint('TTS stop error: $e');
    }
  }

  void dispose() {
    _flutterTts.stop();
  }
}
