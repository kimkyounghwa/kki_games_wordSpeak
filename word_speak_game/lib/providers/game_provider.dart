import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_state.dart';
import '../services/tts_service.dart';
import '../services/stt_service.dart';

class GameProvider extends ChangeNotifier {
  final TtsService _ttsService = TtsService();
  final SttService _sttService = SttService();
  final Random _random = Random();

  GameLanguage _language = GameLanguage.korean;
  GameStatus _status = GameStatus.idle;
  InputMode _inputMode = InputMode.keyboard;
  String _recognizedText = '';
  int _score = 0;
  int _combo = 0;
  int _lives = 5;
  bool _isMicActive = false;
  bool _sttReady = false;

  final List<FallingWord> _fallingWords = [];
  String? _lastClearedWord;

  GameLanguage get language => _language;
  GameStatus get status => _status;
  InputMode get inputMode => _inputMode;
  String get recognizedText => _recognizedText;
  int get score => _score;
  int get combo => _combo;
  int get lives => _lives;
  bool get isMicActive => _isMicActive;
  bool get sttReady => _sttReady;
  List<FallingWord> get fallingWords => _fallingWords;
  String? get lastClearedWord => _lastClearedWord;
  TtsService get ttsService => _ttsService;
  SttService get sttService => _sttService;

  Future<void> setLanguage(GameLanguage lang) async {
    _language = lang;
    await _ttsService.init(lang);
    _sttReady = await _sttService.init();
    notifyListeners();
  }

  void setInputMode(InputMode mode) {
    _inputMode = mode;
    if (mode == InputMode.keyboard && _isMicActive) {
      _sttService.stopListening();
      _isMicActive = false;
    }
    notifyListeners();
  }

  void startGame() {
    _status = GameStatus.playing;
    _score = 0;
    _combo = 0;
    _lives = 5;
    _recognizedText = '';
    _fallingWords.clear();
    _lastClearedWord = null;
    notifyListeners();
  }

  String _getRandomWord() {
    final words = _language == GameLanguage.korean
        ? GameWords.koreanWords
        : GameWords.englishWords;
    return words[_random.nextInt(words.length)];
  }

  void spawnWord() {
    if (_status != GameStatus.playing) return;
    final word = _getRandomWord();
    _fallingWords.add(FallingWord.spawn(word));
    notifyListeners();
  }

  void updateWordProgress(double delta) {
    if (_status != GameStatus.playing) return;

    bool changed = false;
    final toRemove = <String>[];

    for (final fw in _fallingWords) {
      if (fw.cleared) continue;
      fw.progress += delta * fw.speed;
      changed = true;

      if (fw.progress >= 1.0) {
        toRemove.add(fw.id);
        _lives--;
        _combo = 0;
        if (_lives <= 0) {
          _status = GameStatus.gameOver;
        }
      }
    }

    _fallingWords.removeWhere((fw) => toRemove.contains(fw.id));
    _fallingWords.removeWhere((fw) => fw.cleared);

    if (changed) notifyListeners();
  }

  bool checkTypedInput(String input) {
    if (_status != GameStatus.playing) return false;
    final normalized = input.toLowerCase().replaceAll(' ', '').trim();
    if (normalized.isEmpty) return false;

    for (final fw in _fallingWords) {
      if (fw.cleared) continue;
      final target = fw.word.toLowerCase().replaceAll(' ', '').trim();
      if (normalized == target) {
        _clearWord(fw);
        return true;
      }
    }
    return false;
  }

  void checkVoiceInput(String text) {
    if (_status != GameStatus.playing) return;
    final normalized = text.toLowerCase().replaceAll(' ', '').trim();
    if (normalized.isEmpty) return;

    for (final fw in _fallingWords) {
      if (fw.cleared) continue;
      final target = fw.word.toLowerCase().replaceAll(' ', '').trim();
      if (normalized.contains(target) || target.contains(normalized)) {
        if (normalized.length >= (target.length * 0.6)) {
          _clearWord(fw);
          return;
        }
      }
    }
  }

  void _clearWord(FallingWord fw) {
    fw.cleared = true;
    _score += 10;
    _combo += 1;
    _lastClearedWord = fw.word;
    _fallingWords.removeWhere((w) => w.cleared);
    notifyListeners();

    _ttsService.speakSuccess(_language);
    if (_combo >= 3 && _combo % 3 == 0) {
      _ttsService.speakCombo(_language);
    }
  }

  Future<void> startListening() async {
    if (_inputMode != InputMode.voice) return;
    if (!_sttReady) {
      _sttReady = await _sttService.init();
      if (!_sttReady) return;
    }

    _isMicActive = true;
    _recognizedText = '';
    notifyListeners();

    await _sttService.startListening(
      language: _language,
      onResult: (text) {
        _recognizedText = text;
        notifyListeners();
        checkVoiceInput(text);
      },
    );
  }

  Future<void> stopListening() async {
    _isMicActive = false;
    await _sttService.stopListening();
    notifyListeners();
  }

  Future<void> restartListening() async {
    await stopListening();
    await Future.delayed(const Duration(milliseconds: 300));
    await startListening();
  }

  void resetGame() {
    _score = 0;
    _combo = 0;
    _lives = 5;
    _status = GameStatus.idle;
    _recognizedText = '';
    _isMicActive = false;
    _fallingWords.clear();
    _lastClearedWord = null;
    _sttService.stopListening();
    notifyListeners();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    _sttService.dispose();
    super.dispose();
  }
}
