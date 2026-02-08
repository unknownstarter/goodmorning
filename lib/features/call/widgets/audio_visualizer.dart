import 'dart:math';
import 'package:flutter/material.dart';

/// 오디오 시각화 — 7개 수직 바 애니메이션
class AudioVisualizer extends StatefulWidget {
  final bool isActive;
  final bool isListening;

  const AudioVisualizer({
    super.key,
    this.isActive = false,
    this.isListening = false,
  });

  @override
  State<AudioVisualizer> createState() => _AudioVisualizerState();
}

class _AudioVisualizerState extends State<AudioVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final _rng = Random();
  final List<double> _targets = List.filled(7, 0.2);
  final List<double> _current = List.filled(7, 0.2);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    )..addListener(_tick);
    _controller.repeat();
  }

  void _tick() {
    bool changed = false;
    for (int i = 0; i < 7; i++) {
      if ((_current[i] - _targets[i]).abs() < 0.01) {
        _targets[i] = widget.isActive
            ? 0.15 + _rng.nextDouble() * 0.85
            : 0.1 + _rng.nextDouble() * 0.15;
      }
      final next = _current[i] + (_targets[i] - _current[i]) * 0.25;
      if ((next - _current[i]).abs() > 0.001) {
        _current[i] = next;
        changed = true;
      }
    }
    if (changed) setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = !widget.isActive
        ? Colors.white.withValues(alpha: 0.15)
        : widget.isListening
            ? const Color(0xFF34C759).withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.4);

    return SizedBox(
      width: 50,
      height: 24,
      child: CustomPaint(
        painter: _BarPainter(_current, color),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _BarPainter(this.values, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / (values.length * 2 - 1);
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < values.length; i++) {
      final x = i * barWidth * 2 + barWidth / 2;
      final barHeight = size.height * values[i];
      final top = (size.height - barHeight) / 2;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - barWidth / 2, top, barWidth, barHeight),
          Radius.circular(barWidth / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) => true;
}
