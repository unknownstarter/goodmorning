import 'package:flutter/material.dart';

/// 동심원 리플 애니메이션 — 전화 수신 화면 배경
class RippleRings extends StatefulWidget {
  const RippleRings({super.key});

  @override
  State<RippleRings> createState() => _RippleRingsState();
}

class _RippleRingsState extends State<RippleRings>
    with TickerProviderStateMixin {
  static const _ringCount = 4;
  static const _duration = Duration(milliseconds: 3000);
  static const _stagger = Duration(milliseconds: 750);

  late final List<AnimationController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_ringCount, (i) {
      final c = AnimationController(vsync: this, duration: _duration);
      Future.delayed(_stagger * i, () {
        if (mounted) c.repeat();
      });
      return c;
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RipplePainter(_controllers),
      size: Size.infinite,
    );
  }
}

class _RipplePainter extends CustomPainter {
  final List<AnimationController> controllers;

  _RipplePainter(this.controllers) : super(repaint: _MergedListenable(controllers));

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.38);
    final maxRadius = size.width * 0.45;

    for (int i = 0; i < controllers.length; i++) {
      final t = controllers[i].value;
      final curved = Curves.easeOut.transform(t);
      final radius = maxRadius * curved;
      final opacity = (1.0 - curved) * 0.12;
      final strokeWidth = 1.5 - (curved * 0.75);

      if (opacity <= 0 || radius <= 0) continue;

      final paint = Paint()
        ..color = Colors.white.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) => true;
}

class _MergedListenable extends Listenable {
  final List<AnimationController> controllers;
  _MergedListenable(this.controllers);

  @override
  void addListener(VoidCallback listener) {
    for (final c in controllers) {
      c.addListener(listener);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    for (final c in controllers) {
      c.removeListener(listener);
    }
  }
}
