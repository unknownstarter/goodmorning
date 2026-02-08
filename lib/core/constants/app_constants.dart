class AppConstants {
  AppConstants._();

  // 앱 정보
  static const String appName = 'Goodmorning';
  static const String appTagline = '전화 한 통으로 시작하는 하루';

  // SharedPreferences 키
  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyAlarmHour = 'alarm_hour';
  static const String keyAlarmMinute = 'alarm_minute';
  static const String keyAlarmEnabled = 'alarm_enabled';
  static const String keyRepeatDays = 'repeat_days'; // JSON [1,2,3,4,5]
  static const String keyVoiceGender = 'voice_gender';
  static const String keySourceCalendar = 'source_calendar';
  static const String keySourceWeather = 'source_weather';
  static const String keySourceNews = 'source_news';
  static const String keySourceReminder = 'source_reminder';
  static const String keyGeminiApiKey = 'gemini_api_key';
  static const String keyOpenAiApiKey = 'openai_api_key';
  static const String keyUserProfileJson = 'user_profile_json';

  // 기본값
  static const int defaultAlarmHour = 7;
  static const int defaultAlarmMinute = 30;
  static const String defaultVoiceGender = 'female';

  // 알림
  static const int alarmNotificationId = 1001;
  static const String alarmChannelId = 'goodmorning_alarm';
  static const String alarmChannelName = 'Goodmorning 모닝콜';

  // 통화 상태 타임아웃
  static const Duration silenceTimeout = Duration(seconds: 3);
  static const Duration maxCallDuration = Duration(minutes: 5);
}
