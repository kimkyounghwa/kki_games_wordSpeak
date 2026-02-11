import 'package:flutter/material.dart';

class FallingWordWidget extends StatefulWidget {
  final String word;
  final VoidCallback onReachedBottom;
  final VoidCallback onAnimationStarted;

  const FallingWordWidget({
    super.key,
    required this.word,
    required this.onReachedBottom,
    required this.onAnimationStarted,
  });

  @override
  State<FallingWordWidget> createState() => _FallingWordWidgetState();
}

class _FallingWordWidgetState extends State<FallingWordWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _hasNotifiedStart = false;
  bool _hasNotifiedBottom = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    _controller.addListener(() {
      if (!_hasNotifiedStart && _controller.value > 0.01) {
        _hasNotifiedStart = true;
        widget.onAnimationStarted();
      }
      if (!_hasNotifiedBottom && _controller.value >= 1.0) {
        _hasNotifiedBottom = true;
        widget.onReachedBottom();
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_hasNotifiedBottom) {
        _hasNotifiedBottom = true;
        widget.onReachedBottom();
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeight = constraints.maxHeight;
        return AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final topPosition = _animation.value * (maxHeight - 80);
            final progress = _animation.value;

            Color glowColor;
            if (progress < 0.5) {
              glowColor = Colors.cyanAccent;
            } else if (progress < 0.75) {
              glowColor = Colors.orangeAccent;
            } else {
              glowColor = Colors.redAccent;
            }

            return Column(
              children: [
                SizedBox(height: topPosition),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: glowColor, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: glowColor.withValues(alpha: 0.4),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Text(
                      widget.word,
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: glowColor.withValues(alpha: 0.8),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
