import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 밀어서 받기 슬라이더 — 전화 수신 인터랙션
class SlideToAnswer extends StatefulWidget {
  final VoidCallback onAnswered;
  final VoidCallback onRejected;

  const SlideToAnswer({
    super.key,
    required this.onAnswered,
    required this.onRejected,
  });

  @override
  State<SlideToAnswer> createState() => _SlideToAnswerState();
}

class _SlideToAnswerState extends State<SlideToAnswer>
    with TickerProviderStateMixin {
  double _dragPosition = 0.0;
  late final AnimationController _springBack;
  late final AnimationController _shimmer;

  @override
  void initState() {
    super.initState();
    _springBack = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..addListener(() {
        setState(() {
          _dragPosition = _springBack.value;
        });
      });

    _shimmer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _springBack.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxDrag) {
    setState(() {
      _dragPosition = (_dragPosition + details.delta.dx / maxDrag).clamp(0.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragPosition >= 0.85) {
      HapticFeedback.heavyImpact();
      widget.onAnswered();
    } else {
      // 스프링 복귀
      _springBack.value = _dragPosition;
      _springBack.animateTo(
        0.0,
        curve: Curves.elasticOut,
        duration: const Duration(milliseconds: 400),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 슬라이더 트랙
        LayoutBuilder(
          builder: (context, constraints) {
            final trackWidth = constraints.maxWidth;
            const trackHeight = 64.0;
            const handleSize = 56.0;
            final maxDrag = trackWidth - handleSize - 8;

            return Container(
              width: trackWidth,
              height: trackHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: Colors.white.withValues(alpha: 0.08),
              ),
              child: Stack(
                children: [
                  // 밀어서 받기 텍스트 + shimmer
                  Center(
                    child: AnimatedBuilder(
                      animation: _shimmer,
                      builder: (context, _) {
                        return ShaderMask(
                          shaderCallback: (bounds) {
                            return LinearGradient(
                              begin: Alignment(-1.0 + _shimmer.value * 3, 0),
                              end: Alignment(-0.5 + _shimmer.value * 3, 0),
                              colors: [
                                Colors.white.withValues(alpha: 0.3),
                                Colors.white.withValues(alpha: 0.7),
                                Colors.white.withValues(alpha: 0.3),
                              ],
                            ).createShader(bounds);
                          },
                          blendMode: BlendMode.srcIn,
                          child: const Text(
                            '밀어서 받기',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 2,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // 드래그 핸들
                  Positioned(
                    left: 4 + _dragPosition * maxDrag,
                    top: 4,
                    child: GestureDetector(
                      onHorizontalDragUpdate: (d) => _onDragUpdate(d, maxDrag),
                      onHorizontalDragEnd: _onDragEnd,
                      child: Container(
                        width: handleSize,
                        height: handleSize,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF34C759),
                        ),
                        child: const Icon(
                          Icons.phone,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),

        const SizedBox(height: 24),

        // 거절 텍스트 버튼
        GestureDetector(
          onTap: widget.onRejected,
          child: Text(
            '거절',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 15,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}
