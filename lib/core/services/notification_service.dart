import 'package:alarm/alarm.dart' as alarm_pkg;
import '../models/app_models.dart';
import '../constants/app_constants.dart';
import 'callkit_service.dart';

/// 알람 트리거 시 콜백 (앱 라우팅용)
typedef OnAlarmTriggered = void Function();

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _callKit = CallKitService();

  OnAlarmTriggered? onAlarmTriggered;
  static const _alarmId = 42;

  Future<void> initialize() async {
    await alarm_pkg.Alarm.init();
    await _callKit.initialize();

    // 알람 발동 → CallKit 수신 화면 표시
    alarm_pkg.Alarm.ringing.listen((_) async {
      // alarm 패키지의 소리를 멈추고 CallKit으로 전환
      await alarm_pkg.Alarm.stop(_alarmId);
      await _callKit.showIncomingCall();
    });

    // CallKit 수락 → 앱 라우팅
    _callKit.onAccepted = () {
      onAlarmTriggered?.call();
    };

    // CallKit 거절 → 정리
    _callKit.onDeclined = () {
      _callKit.endAllCalls();
    };
  }

  Future<bool> requestPermission() async {
    return true;
  }

  /// CallKit 서비스 접근 (외부에서 통화 종료 등)
  CallKitService get callKit => _callKit;

  Future<void> scheduleAlarm(AlarmSettings alarm) async {
    await cancelAlarm();

    if (!alarm.enabled) return;

    final now = DateTime.now();

    var scheduledDate = DateTime(
      now.year,
      now.month,
      now.day,
      alarm.hour,
      alarm.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    if (alarm.repeatDays.isNotEmpty) {
      while (!alarm.repeatDays.contains(scheduledDate.weekday)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }
    }

    final alarmSettings = alarm_pkg.AlarmSettings(
      id: _alarmId,
      dateTime: scheduledDate,
      assetAudioPath: 'assets/sounds/ringtone.wav',
      notificationSettings: const alarm_pkg.NotificationSettings(
        title: AppConstants.appName,
        body: '모닝콜이 도착했어요!',
      ),
      loopAudio: true,
      vibrate: true,
      volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 1.0),
    );

    await alarm_pkg.Alarm.set(alarmSettings: alarmSettings);
  }

  Future<void> cancelAlarm() async {
    await alarm_pkg.Alarm.stop(_alarmId);
  }

  /// 즉시 알람 발동 (테스트용)
  Future<void> triggerTestAlarm() async {
    final alarmSettings = alarm_pkg.AlarmSettings(
      id: _alarmId + 1,
      dateTime: DateTime.now().add(const Duration(seconds: 1)),
      assetAudioPath: 'assets/sounds/ringtone.wav',
      notificationSettings: const alarm_pkg.NotificationSettings(
        title: AppConstants.appName,
        body: '모닝콜 테스트입니다!',
      ),
      loopAudio: false,
      vibrate: true,
      volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 0.8),
    );

    await alarm_pkg.Alarm.set(alarmSettings: alarmSettings);
  }
}
