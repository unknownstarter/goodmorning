import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/app_models.dart';
import '../../../core/providers/call_provider.dart';
import '../../../core/providers/preferences_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/persona_avatar.dart';

/// iOS 18 스타일 수신 전화 화면
class IncomingCallScreen extends ConsumerStatefulWidget {
  const IncomingCallScreen({super.key});

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
  Timer? _hapticTimer;

  // 실제 iPhone 전화 진동 패턴 (ms)
  static const _hapticPattern = [
    0, 200, 100, 200, 100, 500, 200, 200, 100, 200, 100, 500,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(callServiceProvider).startRinging();
      ref.read(callStateProvider.notifier).state = CallState.ringing;
      _startHapticPattern();
    });
  }

  void _startHapticPattern() {
    _hapticTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _playHapticSequence();
    });
    _playHapticSequence();
  }

  Future<void> _playHapticSequence() async {
    for (int i = 0; i < _hapticPattern.length; i++) {
      if (!mounted) return;
      final ms = _hapticPattern[i];
      if (i.isEven) {
        if (ms > 0) await Future.delayed(Duration(milliseconds: ms));
      } else {
        HapticFeedback.mediumImpact();
        await Future.delayed(Duration(milliseconds: ms));
      }
    }
  }

  @override
  void dispose() {
    _hapticTimer?.cancel();
    super.dispose();
  }

  void _rejectAndGoHome() async {
    HapticFeedback.mediumImpact();
    await ref.read(callServiceProvider).rejectCall();
    if (mounted) context.go('/');
  }

  void _acceptCall() {
    HapticFeedback.mediumImpact();
    if (mounted) context.go('/active-call');
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesProvider);
    final mq = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: mq.size.height * 0.08),

            // 아바타 (상단)
            PersonaAvatar(gender: prefs.gender, size: 96),
            const SizedBox(height: 14),

            // 발신자 이름
            const Text(
              'Goodmorning',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 4),

            // 부제
            Text(
              '모닝콜',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
            ),

            const Spacer(),

            // 상단 소형 버튼 (알림 / 메시지)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 64),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallActionButton(
                    icon: CupertinoIcons.bell_fill,
                    label: '알림',
                    backgroundColor: AppTheme.white15,
                    size: 56,
                    iconSize: 22,
                    onTap: _rejectAndGoHome,
                  ),
                  _CallActionButton(
                    icon: CupertinoIcons.chat_bubble_fill,
                    label: '메시지',
                    backgroundColor: AppTheme.white15,
                    size: 56,
                    iconSize: 22,
                    onTap: _rejectAndGoHome,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 하단 대형 버튼 (거절 / 수락)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 64),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _CallActionButton(
                    icon: CupertinoIcons.phone_down_fill,
                    label: '거절',
                    backgroundColor: AppTheme.reject,
                    size: 64,
                    iconSize: 28,
                    onTap: _rejectAndGoHome,
                  ),
                  _CallActionButton(
                    icon: CupertinoIcons.phone_fill,
                    label: '수락',
                    backgroundColor: AppTheme.accept,
                    size: 64,
                    iconSize: 28,
                    onTap: _acceptCall,
                  ),
                ],
              ),
            ),

            SizedBox(height: mq.size.height * 0.06),
          ],
        ),
      ),
    );
  }
}

/// 수신 전화 화면 액션 버튼
class _CallActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final double size;
  final double iconSize;
  final VoidCallback onTap;

  const _CallActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.size,
    required this.iconSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: backgroundColor,
            ),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
