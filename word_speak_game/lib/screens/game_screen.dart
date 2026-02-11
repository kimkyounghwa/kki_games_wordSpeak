import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../models/game_state.dart';
import '../providers/game_provider.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  Timer? _spawnTimer;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _textFocusNode = FocusNode();
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _beginGame();
    });
  }

  void _beginGame() {
    final provider = context.read<GameProvider>();
    provider.startGame();
    _lastTick = Duration.zero;
    _ticker.start();
    _startSpawning();

    if (provider.inputMode == InputMode.voice) {
      provider.startListening();
    }
  }

  void _startSpawning() {
    _spawnTimer?.cancel();
    _spawnTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted) return;
      final provider = context.read<GameProvider>();
      if (provider.status == GameStatus.playing) {
        provider.spawnWord();
      }
    });
    // Spawn first word immediately
    final provider = context.read<GameProvider>();
    provider.spawnWord();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final provider = context.read<GameProvider>();
    if (provider.status != GameStatus.playing) {
      return;
    }

    final dt = _lastTick == Duration.zero
        ? 0.016
        : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;

    // Base fall speed: full screen in ~8 seconds => delta ~0.125/s
    provider.updateWordProgress(dt * 0.125);
  }

  void _onSubmitTyped(String value) {
    if (value.trim().isEmpty) return;
    final provider = context.read<GameProvider>();
    final matched = provider.checkTypedInput(value);
    _textController.clear();
    if (!matched) {
      // Brief shake feedback could be added here
    }
    _textFocusNode.requestFocus();
  }

  void _restartGame() {
    _spawnTimer?.cancel();
    if (_ticker.isActive) _ticker.stop();
    _beginGame();
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _ticker.dispose();
    _textController.dispose();
    _textFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
          ),
        ),
        child: SafeArea(
          child: Consumer<GameProvider>(
            builder: (context, provider, _) {
              return Stack(
                children: [
                  Column(
                    children: [
                      _buildTopBar(provider),
                      Expanded(child: _buildGameArea(provider)),
                      _buildBottomInput(provider),
                    ],
                  ),
                  if (provider.status == GameStatus.gameOver)
                    _buildGameOverOverlay(provider),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ─── Top Bar ───
  Widget _buildTopBar(GameProvider provider) {
    final isKorean = provider.language == GameLanguage.korean;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Back
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white70),
            onPressed: () {
              _spawnTimer?.cancel();
              if (_ticker.isActive) _ticker.stop();
              provider.resetGame();
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(width: 4),
          // Lives
          Row(
            children: List.generate(5, (i) {
              return Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Icon(
                  i < provider.lives ? Icons.favorite : Icons.favorite_border,
                  color: i < provider.lives ? Colors.redAccent : Colors.white24,
                  size: 20,
                ),
              );
            }),
          ),
          const Spacer(),
          // Score
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  '${provider.score}',
                  style: const TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Combo
          if (provider.combo > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: provider.combo >= 3
                    ? Colors.orange.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: provider.combo >= 3
                    ? Border.all(color: Colors.orange, width: 1.5)
                    : null,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_fire_department,
                    color: provider.combo >= 3 ? Colors.orange : Colors.grey,
                    size: 18,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'x${provider.combo}',
                    style: TextStyle(
                      color: provider.combo >= 3 ? Colors.orange : Colors.white,
                      fontSize: 16, fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 8),
          // Input mode toggle
          _buildInputModeToggle(provider, isKorean),
        ],
      ),
    );
  }

  Widget _buildInputModeToggle(GameProvider provider, bool isKorean) {
    final isVoice = provider.inputMode == InputMode.voice;
    return GestureDetector(
      onTap: () {
        final newMode = isVoice ? InputMode.keyboard : InputMode.voice;
        provider.setInputMode(newMode);
        if (newMode == InputMode.voice) {
          provider.startListening();
        } else {
          _textFocusNode.requestFocus();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isVoice
              ? Colors.redAccent.withValues(alpha: 0.25)
              : Colors.cyanAccent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isVoice ? Colors.redAccent : Colors.cyanAccent,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isVoice ? Icons.mic : Icons.keyboard,
              color: isVoice ? Colors.redAccent : Colors.cyanAccent,
              size: 18,
            ),
            const SizedBox(width: 4),
            Text(
              isVoice
                  ? (isKorean ? '음성' : 'Voice')
                  : (isKorean ? '타자' : 'Type'),
              style: TextStyle(
                color: isVoice ? Colors.redAccent : Colors.cyanAccent,
                fontSize: 13, fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Game Area (falling words) ───
  Widget _buildGameArea(GameProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final areaHeight = constraints.maxHeight;
        final areaWidth = constraints.maxWidth;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Falling words
            for (final fw in provider.fallingWords)
              if (!fw.cleared)
                Positioned(
                  top: fw.progress * (areaHeight - 50),
                  left: fw.horizontalPosition * (areaWidth - 120),
                  child: _FallingWordBubble(
                    word: fw.word,
                    progress: fw.progress,
                  ),
                ),
            // Cleared word flash
            if (provider.lastClearedWord != null)
              Positioned(
                top: areaHeight * 0.4,
                left: 0,
                right: 0,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(provider.lastClearedWord! + provider.score.toString()),
                    tween: Tween(begin: 1.0, end: 0.0),
                    duration: const Duration(milliseconds: 800),
                    builder: (context, opacity, child) {
                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(
                          scale: 1.0 + (1.0 - opacity) * 0.5,
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      provider.language == GameLanguage.korean
                          ? '정확합니다!'
                          : 'Correct!',
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            // Voice recognized text display
            if (provider.inputMode == InputMode.voice &&
                provider.recognizedText.isNotEmpty)
              Positioned(
                bottom: 8,
                left: 16,
                right: 16,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '"${provider.recognizedText}"',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ─── Bottom Input ───
  Widget _buildBottomInput(GameProvider provider) {
    final isKorean = provider.language == GameLanguage.korean;

    if (provider.status == GameStatus.gameOver) {
      return const SizedBox(height: 80);
    }

    if (provider.inputMode == InputMode.keyboard) {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                focusNode: _textFocusNode,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: InputDecoration(
                  hintText: isKorean ? '단어를 입력하세요...' : 'Type the word...',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.08),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(
                      color: Colors.cyanAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(
                      color: Colors.cyanAccent.withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(
                      color: Colors.cyanAccent, width: 1.5,
                    ),
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.send, color: Colors.cyanAccent),
                    onPressed: () => _onSubmitTyped(_textController.text),
                  ),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: _onSubmitTyped,
              ),
            ),
          ],
        ),
      );
    }

    // Voice mode bottom bar
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => provider.restartListening(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: provider.isMicActive
                    ? Colors.redAccent.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                border: Border.all(
                  color: provider.isMicActive ? Colors.redAccent : Colors.white24,
                  width: 2,
                ),
              ),
              child: Icon(
                provider.isMicActive ? Icons.mic : Icons.mic_off,
                color: provider.isMicActive ? Colors.redAccent : Colors.white38,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            provider.isMicActive
                ? (isKorean ? '듣고 있습니다...' : 'Listening...')
                : (isKorean ? '탭하여 다시 시작' : 'Tap to restart'),
            style: TextStyle(
              color: provider.isMicActive ? Colors.redAccent : Colors.white38,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Game Over Overlay ───
  Widget _buildGameOverOverlay(GameProvider provider) {
    final isKorean = provider.language == GameLanguage.korean;
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sentiment_dissatisfied,
                color: Colors.redAccent, size: 80),
            const SizedBox(height: 16),
            Text(
              isKorean ? '게임 오버' : 'Game Over',
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isKorean
                  ? '최종 점수: ${provider.score}'
                  : 'Final Score: ${provider.score}',
              style: const TextStyle(
                color: Colors.white, fontSize: 24,
              ),
            ),
            if (provider.combo > 0) ...[
              const SizedBox(height: 4),
              Text(
                isKorean
                    ? '최대 콤보: ${provider.combo}'
                    : 'Max Combo: ${provider.combo}',
                style: const TextStyle(color: Colors.orange, fontSize: 18),
              ),
            ],
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildOverlayButton(
                  label: isKorean ? '다시 하기' : 'Retry',
                  color: Colors.greenAccent,
                  onTap: _restartGame,
                ),
                const SizedBox(width: 16),
                _buildOverlayButton(
                  label: isKorean ? '나가기' : 'Exit',
                  color: Colors.white70,
                  onTap: () {
                    _spawnTimer?.cancel();
                    if (_ticker.isActive) _ticker.stop();
                    provider.resetGame();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: color, width: 2),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color, fontSize: 18, fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// ─── Individual falling word bubble ───
class _FallingWordBubble extends StatelessWidget {
  final String word;
  final double progress;

  const _FallingWordBubble({required this.word, required this.progress});

  @override
  Widget build(BuildContext context) {
    Color glowColor;
    if (progress < 0.5) {
      glowColor = Colors.cyanAccent;
    } else if (progress < 0.75) {
      glowColor = Colors.orangeAccent;
    } else {
      glowColor = Colors.redAccent;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: glowColor, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.35),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(
        word,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: [
            Shadow(color: glowColor.withValues(alpha: 0.7), blurRadius: 8),
          ],
        ),
      ),
    );
  }
}
