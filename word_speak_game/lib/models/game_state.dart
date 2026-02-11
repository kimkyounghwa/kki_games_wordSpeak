import 'dart:math';

enum GameLanguage { korean, english }

enum GameStatus { idle, playing, paused, gameOver }

enum InputMode { voice, keyboard }

class FallingWord {
  final String id;
  final String word;
  final double horizontalPosition; // 0.0 ~ 1.0
  final double speed; // multiplier
  double progress; // 0.0 (top) ~ 1.0 (bottom)
  bool cleared;

  FallingWord({
    required this.id,
    required this.word,
    required this.horizontalPosition,
    this.speed = 1.0,
    this.progress = 0.0,
    this.cleared = false,
  });

  static int _idCounter = 0;

  factory FallingWord.spawn(String word) {
    final random = Random();
    _idCounter++;
    return FallingWord(
      id: 'word_$_idCounter',
      word: word,
      horizontalPosition: 0.1 + random.nextDouble() * 0.8,
      speed: 0.7 + random.nextDouble() * 0.6,
    );
  }
}

class GameWords {
  static const List<String> koreanWords = [
    '사과', '바나나', '포도', '딸기', '수박',
    '오렌지', '레몬', '키위', '망고', '복숭아',
    '고양이', '강아지', '토끼', '거북이', '사자',
    '호랑이', '코끼리', '기린', '펭귄', '돌고래',
    '학교', '병원', '도서관', '공원', '시장',
    '하늘', '바다', '산', '강', '꽃',
    '자동차', '비행기', '기차', '자전거', '배',
  ];

  static const List<String> englishWords = [
    'Apple', 'Banana', 'Grape', 'Strawberry', 'Watermelon',
    'Orange', 'Lemon', 'Kiwi', 'Mango', 'Peach',
    'Cat', 'Dog', 'Rabbit', 'Turtle', 'Lion',
    'Tiger', 'Elephant', 'Giraffe', 'Penguin', 'Dolphin',
    'School', 'Hospital', 'Library', 'Park', 'Market',
    'Sky', 'Ocean', 'Mountain', 'River', 'Flower',
    'Car', 'Airplane', 'Train', 'Bicycle', 'Ship',
  ];
}
