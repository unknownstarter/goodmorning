import 'dart:math';
import 'package:flutter/material.dart';

/// 애니메이션 배경 — 순수 검정 위에 "숨쉬는 빛" 효과
class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({super.key});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackgroundPainter(_controller),
        size: Size.infinite,
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  final AnimationController controller;

  _BackgroundPainter(this.controller) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    // 검정 배경
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.black,
    );

    final t = controller.value * 2 * pi;

    // Blob 1: 좌상단 영역에서 천천히 이동
    final cx1 = size.width * (0.3 + 0.15 * sin(t));
    final cy1 = size.height * (0.25 + 0.1 * cos(t * 0.7));
    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.02),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(cx1, cy1), radius: size.width * 0.5),
      );
    canvas.drawCircle(Offset(cx1, cy1), size.width * 0.5, paint1);

    // Blob 2: 우하단 영역에서 천천히 이동
    final cx2 = size.width * (0.7 + 0.12 * cos(t * 0.5));
    final cy2 = size.height * (0.65 + 0.08 * sin(t * 0.8));
    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.015),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(cx2, cy2), radius: size.width * 0.4),
      );
    canvas.drawCircle(Offset(cx2, cy2), size.width * 0.4, paint2);
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => true;
}
