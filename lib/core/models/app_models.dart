import 'dart:convert';

/// 음성 성별 (2개만)
enum VoiceGender { female, male }

/// LLM 프로바이더
enum LlmProvider { gemini, openai, local }

/// 사용자 프로파일 (JSON 직렬화, SharedPreferences 저장)
class UserProfile {
  final String voiceGender;
  final String briefingPace; // 'slow' | 'normal' | 'fast'
  final Map<String, SectionPreference> sections;
  final double toneDrift;
  final int avgCallDurationSec;
  final Map<String, String> wakePattern; // "mon": "07:02"
  final List<String> recentFeedback;
  final int profileVersion;
  final int sessionCount;
  final DateTime lastUpdated;

  const UserProfile({
    this.voiceGender = 'female',
    this.briefingPace = 'normal',
    this.sections = const {},
    this.toneDrift = 0.0,
    this.avgCallDurationSec = 0,
    this.wakePattern = const {},
    this.recentFeedback = const [],
    this.profileVersion = 1,
    this.sessionCount = 0,
    required this.lastUpdated,
  });

  factory UserProfile.defaultProfile({String voiceGender = 'female'}) {
    return UserProfile(
      voiceGender: voiceGender,
      sections: {
        'calendar': const SectionPreference(detailLevel: 3, skipRate: 0.0),
        'weather': const SectionPreference(detailLevel: 3, skipRate: 0.0),
        'news': const SectionPreference(detailLevel: 3, skipRate: 0.0),
        'reminder': const SectionPreference(detailLevel: 3, skipRate: 0.0),
      },
      lastUpdated: DateTime.now(),
    );
  }

  UserProfile copyWith({
    String? voiceGender,
    String? briefingPace,
    Map<String, SectionPreference>? sections,
    double? toneDrift,
    int? avgCallDurationSec,
    Map<String, String>? wakePattern,
    List<String>? recentFeedback,
    int? profileVersion,
    int? sessionCount,
    DateTime? lastUpdated,
  }) {
    return UserProfile(
      voiceGender: voiceGender ?? this.voiceGender,
      briefingPace: briefingPace ?? this.briefingPace,
      sections: sections ?? this.sections,
      toneDrift: toneDrift ?? this.toneDrift,
      avgCallDurationSec: avgCallDurationSec ?? this.avgCallDurationSec,
      wakePattern: wakePattern ?? this.wakePattern,
      recentFeedback: recentFeedback ?? this.recentFeedback,
      profileVersion: profileVersion ?? this.profileVersion,
      sessionCount: sessionCount ?? this.sessionCount,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() => {
        'voiceGender': voiceGender,
        'briefingPace': briefingPace,
        'sections': sections.map((k, v) => MapEntry(k, v.toJson())),
        'toneDrift': toneDrift,
        'avgCallDurationSec': avgCallDurationSec,
        'wakePattern': wakePattern,
        'recentFeedback': recentFeedback,
        'profileVersion': profileVersion,
        'sessionCount': sessionCount,
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      voiceGender: json['voiceGender'] as String? ??
          json['persona'] as String? ??
          'female',
      briefingPace: json['briefingPace'] as String? ?? 'normal',
      sections: (json['sections'] as Map<String, dynamic>?)?.map(
            (k, v) =>
                MapEntry(k, SectionPreference.fromJson(v as Map<String, dynamic>)),
          ) ??
          {},
      toneDrift: (json['toneDrift'] as num?)?.toDouble() ?? 0.0,
      avgCallDurationSec: json['avgCallDurationSec'] as int? ?? 0,
      wakePattern: (json['wakePattern'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as String),
          ) ??
          {},
      recentFeedback: (json['recentFeedback'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      profileVersion: json['profileVersion'] as int? ?? 1,
      sessionCount: json['sessionCount'] as int? ?? 0,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : DateTime.now(),
    );
  }
}

/// 섹션별 선호도
class SectionPreference {
  final int detailLevel; // 1-5
  final double skipRate; // 0.0-1.0
  final List<String> topics; // news only

  const SectionPreference({
    this.detailLevel = 3,
    this.skipRate = 0.0,
    this.topics = const [],
  });

  Map<String, dynamic> toJson() => {
        'detailLevel': detailLevel,
        'skipRate': skipRate,
        'topics': topics,
      };

  factory SectionPreference.fromJson(Map<String, dynamic> json) {
    return SectionPreference(
      detailLevel: json['detailLevel'] as int? ?? 3,
      skipRate: (json['skipRate'] as num?)?.toDouble() ?? 0.0,
      topics: (json['topics'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );
  }
}

/// 행동 로그 (SQLite 1행)
class BehaviorLog {
  final String sessionId;
  final DateTime timestamp;
  final int totalDurationSec;
  final Map<String, int> sectionsHeard; // type -> seconds
  final List<String> sectionsSkipped;
  final String? userResponse;
  final bool callCompleted;
  final int dayOfWeek;
  final String alarmTime;

  const BehaviorLog({
    required this.sessionId,
    required this.timestamp,
    required this.totalDurationSec,
    this.sectionsHeard = const {},
    this.sectionsSkipped = const [],
    this.userResponse,
    required this.callCompleted,
    required this.dayOfWeek,
    required this.alarmTime,
  });

  Map<String, dynamic> toMap() => {
        'sessionId': sessionId,
        'timestamp': timestamp.toIso8601String(),
        'totalDurationSec': totalDurationSec,
        'sectionsHeard': jsonEncode(sectionsHeard),
        'sectionsSkipped': jsonEncode(sectionsSkipped),
        'userResponse': userResponse,
        'callCompleted': callCompleted ? 1 : 0,
        'dayOfWeek': dayOfWeek,
        'alarmTime': alarmTime,
      };

  factory BehaviorLog.fromMap(Map<String, dynamic> map) {
    return BehaviorLog(
      sessionId: map['sessionId'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      totalDurationSec: map['totalDurationSec'] as int,
      sectionsHeard:
          (jsonDecode(map['sectionsHeard'] as String) as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, v as int)),
      sectionsSkipped:
          (jsonDecode(map['sectionsSkipped'] as String) as List<dynamic>)
              .map((e) => e as String)
              .toList(),
      userResponse: map['userResponse'] as String?,
      callCompleted: (map['callCompleted'] as int) == 1,
      dayOfWeek: map['dayOfWeek'] as int,
      alarmTime: map['alarmTime'] as String,
    );
  }
}

/// 알람 설정
class AlarmSettings {
  final int hour;
  final int minute;
  final bool enabled;
  final List<int> repeatDays; // 1=월 ~ 7=일

  const AlarmSettings({
    this.hour = 7,
    this.minute = 30,
    this.enabled = false,
    this.repeatDays = const [1, 2, 3, 4, 5],
  });

  AlarmSettings copyWith({
    int? hour,
    int? minute,
    bool? enabled,
    List<int>? repeatDays,
  }) {
    return AlarmSettings(
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      enabled: enabled ?? this.enabled,
      repeatDays: repeatDays ?? this.repeatDays,
    );
  }

  String get timeString {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get periodString => hour < 12 ? 'AM' : 'PM';

  int get hour12 => hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);

  String get repeatDaysJson => jsonEncode(repeatDays);
}

/// 사용자 환경 설정
class UserPreferences {
  final String voiceGender; // 'female' | 'male'
  final bool sourceCalendar;
  final bool sourceWeather;
  final bool sourceNews;
  final bool sourceReminder;

  const UserPreferences({
    this.voiceGender = 'female',
    this.sourceCalendar = true,
    this.sourceWeather = true,
    this.sourceNews = true,
    this.sourceReminder = true,
  });

  VoiceGender get gender =>
      voiceGender == 'male' ? VoiceGender.male : VoiceGender.female;

  UserPreferences copyWith({
    String? voiceGender,
    bool? sourceCalendar,
    bool? sourceWeather,
    bool? sourceNews,
    bool? sourceReminder,
  }) {
    return UserPreferences(
      voiceGender: voiceGender ?? this.voiceGender,
      sourceCalendar: sourceCalendar ?? this.sourceCalendar,
      sourceWeather: sourceWeather ?? this.sourceWeather,
      sourceNews: sourceNews ?? this.sourceNews,
      sourceReminder: sourceReminder ?? this.sourceReminder,
    );
  }
}

/// 통화 상태
enum CallState {
  idle,
  ringing,
  connecting,
  active,
  ended,
}

/// 브리핑 섹션
class BriefingSection {
  final String type; // 'greeting', 'calendar', 'weather', 'news', 'reminder', 'closing'
  final String text;

  const BriefingSection({
    required this.type,
    required this.text,
  });
}

/// 브리핑 콘텐츠
class BriefingContent {
  final String fullScript;
  final List<BriefingSection> sections;
  final DateTime generatedAt;

  const BriefingContent({
    required this.fullScript,
    required this.sections,
    required this.generatedAt,
  });
}
