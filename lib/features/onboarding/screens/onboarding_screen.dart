import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/app_models.dart';
import '../../../core/providers/alarm_provider.dart';
import '../../../core/providers/preferences_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _page = 0;
  VoiceGender _selectedGender = VoiceGender.female;

  final _perms = <String, bool>{
    'notification': false,
    'calendar': false,
    'location': false,
    'microphone': false,
    'reminders': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: switch (_page) {
              0 => _buildWelcome(),
              1 => _buildVoiceSelection(),
              2 => _buildPermissions(),
              _ => _buildDone(),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return Column(
      key: const ValueKey(0),
      children: [
        const Spacer(flex: 3),
        Text(
          'Goodmorning',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                letterSpacing: -1,
              ),
        ),
        const SizedBox(height: 16),
        Text(
          '매일 아침,\n전화 한 통으로\n하루를 시작하세요.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.7,
                fontSize: 17,
              ),
        ),
        const Spacer(flex: 4),
        _Btn(label: '시작하기', onTap: () => setState(() => _page = 1)),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildVoiceSelection() {
    return Column(
      key: const ValueKey(1),
      children: [
        const SizedBox(height: 60),
        Text(
          '목소리 선택',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          '어떤 목소리로 깨워드릴까요?',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 48),

        Row(
          children: [
            Expanded(
              child: _VoiceCard(
                label: '여성',
                icon: CupertinoIcons.person_crop_circle,
                selected: _selectedGender == VoiceGender.female,
                onTap: () => setState(() => _selectedGender = VoiceGender.female),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _VoiceCard(
                label: '남성',
                icon: CupertinoIcons.person_crop_circle_fill,
                selected: _selectedGender == VoiceGender.male,
                onTap: () => setState(() => _selectedGender = VoiceGender.male),
              ),
            ),
          ],
        ),

        const Spacer(),
        _Btn(
          label: '다음',
          onTap: () {
            ref.read(userPreferencesProvider.notifier).setVoiceGender(_selectedGender);
            setState(() => _page = 2);
          },
        ),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildPermissions() {
    return Column(
      key: const ValueKey(2),
      children: [
        const Spacer(flex: 1),
        Text(
          '권한 설정',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          '더 나은 모닝콜을 위해 필요해요.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 36),

        _PermRow(
          icon: CupertinoIcons.bell,
          label: '알림',
          done: _perms['notification']!,
          onTap: () async {
            final ok = await NotificationService().requestPermission();
            setState(() => _perms['notification'] = ok);
          },
        ),
        _PermRow(
          icon: CupertinoIcons.calendar,
          label: '캘린더',
          done: _perms['calendar']!,
          onTap: () async {
            final s = await Permission.calendarFullAccess.request();
            setState(() => _perms['calendar'] = s.isGranted);
          },
        ),
        _PermRow(
          icon: CupertinoIcons.location,
          label: '위치',
          done: _perms['location']!,
          onTap: () async {
            final s = await Permission.locationWhenInUse.request();
            setState(() => _perms['location'] = s.isGranted);
          },
        ),
        _PermRow(
          icon: CupertinoIcons.mic,
          label: '마이크',
          done: _perms['microphone']!,
          onTap: () async {
            final s = await Permission.microphone.request();
            setState(() => _perms['microphone'] = s.isGranted);
          },
        ),
        _PermRow(
          icon: CupertinoIcons.list_bullet,
          label: '리마인더',
          done: _perms['reminders']!,
          onTap: () async {
            final s = await Permission.reminders.request();
            setState(() => _perms['reminders'] = s.isGranted);
          },
        ),

        const Spacer(flex: 2),
        _Btn(label: '다음', onTap: () => setState(() => _page = 3)),
        const SizedBox(height: 48),
      ],
    );
  }

  Widget _buildDone() {
    final genderLabel = _selectedGender == VoiceGender.female ? '여성' : '남성';
    return Column(
      key: const ValueKey(3),
      children: [
        const Spacer(flex: 3),
        const Icon(CupertinoIcons.checkmark_circle,
            size: 48, color: AppTheme.white),
        const SizedBox(height: 24),
        Text('준비 완료', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        Text(
          'Goodmorning가 $genderLabel 목소리로\n내일 아침 깨워드릴게요.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
        const Spacer(flex: 4),
        _Btn(
          label: '시작',
          onTap: () async {
            final prefs = ref.read(sharedPreferencesProvider);
            await prefs.setBool(AppConstants.keyOnboardingComplete, true);
            if (mounted) context.go('/');
          },
        ),
        const SizedBox(height: 48),
      ],
    );
  }
}

class _VoiceCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _VoiceCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppTheme.white : AppTheme.white15,
            width: selected ? 1.5 : 0.5,
          ),
          color: selected ? AppTheme.white08 : Colors.transparent,
        ),
        child: Column(
          children: [
            Icon(icon,
                size: 40,
                color: selected ? AppTheme.white : AppTheme.white40),
            const SizedBox(height: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? AppTheme.white : AppTheme.white70,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  final VoidCallback onTap;

  const _PermRow({
    required this.icon,
    required this.label,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: done ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border:
              Border(bottom: BorderSide(color: AppTheme.white08, width: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppTheme.white40),
            const SizedBox(width: 16),
            Text(label, style: Theme.of(context).textTheme.bodyLarge),
            const Spacer(),
            if (done)
              const Icon(CupertinoIcons.checkmark,
                  size: 18, color: AppTheme.white)
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.white15),
                ),
                child: Text('허용',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: AppTheme.white70, fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Btn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.black,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
