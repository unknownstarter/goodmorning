import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/app_models.dart';
import '../../../core/services/call_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/providers/call_provider.dart';
import '../../../core/providers/preferences_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/audio_visualizer.dart';

class ActiveCallScreen extends ConsumerStatefulWidget {
  const ActiveCallScreen({super.key});

  @override
  ConsumerState<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends ConsumerState<ActiveCallScreen>
    with TickerProviderStateMixin {
  int _seconds = 0;
  Timer? _timer;
  String _subtitle = '';
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _started = false;
  bool _isConnecting = true;
  late final CallService _callService;

  late final AnimationController _dotController;

  @override
  void initState() {
    super.initState();
    _callService = ref.read(callServiceProvider);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _seconds++);
    });
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (_started) return;
    _started = true;

    final call = ref.read(callServiceProvider);
    final prefs = ref.read(userPreferencesProvider);

    call.onSpeakingText = (t) {
      if (mounted) {
        setState(() {
          _subtitle = t;
          _isListening = false;
          _isSpeaking = true;
          _isConnecting = false;
        });
      }
    };
    call.onStateChanged = (s) {
      if (!mounted) return;
      // active 상태에서 listening 모드 진입은 onUserSpeech 콜백으로 감지
      if (s == CallState.ended) {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) context.go('/');
        });
      }
    };
    call.onUserSpeech = (t) {
      if (mounted) {
        setState(() {
          _subtitle = t;
          _isListening = true;
          _isSpeaking = false;
        });
      }
    };

    await call.acceptCall(prefs);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dotController.dispose();
    _callService.onSpeakingText = null;
    _callService.onStateChanged = null;
    _callService.onUserSpeech = null;
    _callService.endCall();
    super.dispose();
  }

  String get _time {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // 헤더
              Text(
                'Goodmorning',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      letterSpacing: 3,
                      fontSize: 12,
                    ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 오디오 시각화
                  AudioVisualizer(
                    isActive: _isSpeaking || _isListening,
                    isListening: _isListening,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _time,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFeatures: [const FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),

              const Spacer(flex: 1),

              // 자막 영역
              Expanded(
                flex: 5,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.white08, width: 1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isListening
                                ? CupertinoIcons.mic_fill
                                : CupertinoIcons.waveform,
                            size: 14,
                            color: _isListening
                                ? AppTheme.accept
                                : AppTheme.white40,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isListening ? '듣는 중' : '브리핑',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: _isListening
                                      ? AppTheme.accept
                                      : AppTheme.white40,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: _isConnecting
                            ? _buildConnectingDots()
                            : AnimatedSwitcher(
                                duration: const Duration(milliseconds: 400),
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.05),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: SingleChildScrollView(
                                  key: ValueKey(_subtitle),
                                  child: Text(
                                    _subtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(height: 1.7),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 1),

              // 종료 버튼
              GestureDetector(
                onTap: () async {
                  final call = ref.read(callServiceProvider);
                  final nav = GoRouter.of(context);
                  await call.endCall();
                  await NotificationService().callKit.endAllCalls();
                  if (mounted) nav.go('/');
                },
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.reject,
                  ),
                  child: const Icon(
                    CupertinoIcons.phone_down_fill,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text('종료',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 13,
                      )),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  /// 연결 중... 3개 dot stagger 애니메이션
  Widget _buildConnectingDots() {
    return Center(
      child: AnimatedBuilder(
        animation: _dotController,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '연결 중',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: AppTheme.white40),
              ),
              const SizedBox(width: 2),
              for (int i = 0; i < 3; i++) ...[
                _buildDot(i),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildDot(int index) {
    // 각 dot은 0.0~1.0 주기에서 stagger
    final offset = index * 0.2;
    final t = (_dotController.value + offset) % 1.0;
    final opacity = (t < 0.5) ? t * 2 : (1.0 - t) * 2;

    return Padding(
      padding: const EdgeInsets.only(left: 1),
      child: Text(
        '.',
        style: TextStyle(
          color: AppTheme.white40.withValues(alpha: 0.3 + opacity * 0.7),
          fontSize: 17,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
