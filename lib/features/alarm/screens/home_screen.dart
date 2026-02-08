import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/alarm_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarm = ref.watch(alarmSettingsProvider);

    ref.listen(alarmSettingsProvider, (prev, next) {
      NotificationService().scheduleAlarm(next);
    });

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 상단 바
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Text(
                    'Goodmorning',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 2,
                          fontSize: 13,
                        ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => context.push('/settings'),
                    child: const Icon(
                      CupertinoIcons.slider_horizontal_3,
                      color: AppTheme.white40,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 3),

            // 시간 표시
            GestureDetector(
              onTap: () => _showTimePicker(context, ref),
              child: Column(
                children: [
                  Text(
                    alarm.timeString,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontFeatures: [const FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alarm.periodString,
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // 알람 토글
            GestureDetector(
              onTap: () => ref
                  .read(alarmSettingsProvider.notifier)
                  .setEnabled(!alarm.enabled),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: alarm.enabled ? AppTheme.white : AppTheme.white15,
                    width: 1,
                  ),
                ),
                child: Text(
                  alarm.enabled ? 'ON' : 'OFF',
                  style: TextStyle(
                    color: alarm.enabled ? AppTheme.white : AppTheme.white40,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // 반복 요일
            _DaySelector(
              selectedDays: alarm.repeatDays,
              onToggle: (d) =>
                  ref.read(alarmSettingsProvider.notifier).toggleDay(d),
            ),

            const Spacer(flex: 4),

            // 테스트 버튼
            GestureDetector(
              onTap: () => context.push('/active-call'),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppTheme.white,
                ),
                alignment: Alignment.center,
                child: const Text(
                  '모닝콜 테스트',
                  style: TextStyle(
                    color: AppTheme.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  void _showTimePicker(BuildContext context, WidgetRef ref) {
    final alarm = ref.read(alarmSettingsProvider);
    var selected = Duration(hours: alarm.hour, minutes: alarm.minute);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.black3,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SizedBox(
        height: 320,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.white15,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Text('취소',
                        style: TextStyle(
                            color: AppTheme.white40, fontSize: 16)),
                  ),
                  GestureDetector(
                    onTap: () {
                      ref.read(alarmSettingsProvider.notifier).setTime(
                            selected.inHours,
                            selected.inMinutes % 60,
                          );
                      Navigator.pop(ctx);
                    },
                    child: const Text('완료',
                        style: TextStyle(
                            color: AppTheme.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  brightness: Brightness.dark,
                ),
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  initialTimerDuration: selected,
                  onTimerDurationChanged: (d) => selected = d,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaySelector extends StatelessWidget {
  final List<int> selectedDays;
  final ValueChanged<int> onToggle;

  const _DaySelector({required this.selectedDays, required this.onToggle});

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(7, (i) {
        final day = i + 1;
        final on = selectedDays.contains(day);
        return GestureDetector(
          onTap: () => onToggle(day),
          child: Container(
            width: 38,
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? AppTheme.white : Colors.transparent,
              border: on ? null : Border.all(color: AppTheme.white15, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              _labels[i],
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: on ? AppTheme.black : AppTheme.white40,
              ),
            ),
          ),
        );
      }),
    );
  }
}
