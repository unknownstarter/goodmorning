import 'dart:convert';
import '../models/app_models.dart';
import 'calendar_service.dart';
import 'news_service.dart';
import 'reminder_service.dart';
import 'weather_service.dart';

class PromptBuilderService {
  static final PromptBuilderService _instance = PromptBuilderService._();
  factory PromptBuilderService() => _instance;
  PromptBuilderService._();

  /// 브리핑용 시스템 프롬프트 생성
  String buildBriefingPrompt({
    required VoiceGender gender,
    required UserProfile profile,
    required String timeOfDay,
  }) {
    final toneDesc = gender == VoiceGender.female
        ? '친절하고 따뜻한 여성 비서'
        : '차분하고 든든한 남성 비서';

    final paceGuide = switch (profile.briefingPace) {
      'slow' => '천천히 상세하게 설명하세요. 정보 사이에 여유를 두세요.',
      'fast' => '핵심만 빠르게 전달하세요. 불필요한 수식어를 줄이세요.',
      _ => '적당한 속도로 전달하세요.',
    };

    final sectionNotes = StringBuffer();
    for (final entry in profile.sections.entries) {
      final pref = entry.value;
      if (pref.skipRate > 0.7) {
        sectionNotes.writeln('- ${entry.key}: 사용자가 자주 건너뛰는 섹션이므로 매우 짧게');
      } else if (pref.detailLevel <= 2) {
        sectionNotes.writeln('- ${entry.key}: 간략하게 (상세도 ${pref.detailLevel}/5)');
      } else if (pref.detailLevel >= 4) {
        sectionNotes.writeln('- ${entry.key}: 상세하게 (상세도 ${pref.detailLevel}/5)');
      }
    }

    final feedbackNote = profile.recentFeedback.isNotEmpty
        ? '최근 피드백: ${profile.recentFeedback.take(3).join(', ')}'
        : '';

    return '''당신은 Goodmorning의 모닝콜 AI입니다.
역할: $toneDesc
시간: $timeOfDay

[사용자 프로파일]
- 선호 브리핑 속도: ${profile.briefingPace}
- 통화 평균 시간: ${profile.avgCallDurationSec}초
- 톤 조정: ${profile.toneDrift}
${feedbackNote.isNotEmpty ? '- $feedbackNote' : ''}

[섹션별 선호도]
${sectionNotes.toString().trimRight()}

규칙:
- 실제 사람이 전화로 말하는 것처럼 자연스럽게 대화하세요
- 인사로 시작해서, 일정, 리마인더, 날씨, 뉴스를 자연스럽게 전달합니다
- 문장 사이에 "음...", "아 그리고", "근데" 같은 자연스러운 연결어를 사용하세요
- 정보에 대한 감정적 리액션을 넣으세요 (바쁘겠다!, 좋은 날이네~)
- $paceGuide
- 전체 1~2분 분량으로 짧게 유지하세요
- 마무리 인사로 끝내세요''';
  }

  /// 브리핑용 유저 메시지 생성
  String buildBriefingUserMessage({
    required List<CalendarEvent> events,
    List<ReminderItem> reminders = const [],
    List<NewsItem> news = const [],
    required WeatherData? weather,
    required UserProfile profile,
  }) {
    final buf = StringBuffer();

    // 일정
    final calendarPref = profile.sections['calendar'];
    if (events.isNotEmpty) {
      buf.writeln('오늘 일정:');
      final limit = calendarPref != null && calendarPref.detailLevel <= 2
          ? 2
          : events.length;
      for (var i = 0; i < limit && i < events.length; i++) {
        final e = events[i];
        if (e.isAllDay) {
          buf.writeln('- ${e.title} (종일)');
        } else {
          final h = e.start.hour.toString().padLeft(2, '0');
          final m = e.start.minute.toString().padLeft(2, '0');
          buf.writeln('- $h:$m ${e.title}');
        }
      }
      if (events.length > limit) {
        buf.writeln('- 외 ${events.length - limit}건');
      }
    } else {
      buf.writeln('오늘 일정: 없음');
    }

    // 리마인더
    if (reminders.isNotEmpty) {
      buf.writeln('오늘 리마인더:');
      for (var i = 0; i < reminders.length && i < 5; i++) {
        final r = reminders[i];
        final due = r.dueDate != null
            ? ' (${r.dueDate!.hour.toString().padLeft(2, '0')}:${r.dueDate!.minute.toString().padLeft(2, '0')}까지)'
            : '';
        buf.writeln('- ${r.title}$due');
      }
      if (reminders.length > 5) {
        buf.writeln('- 외 ${reminders.length - 5}건');
      }
    }

    // 날씨
    if (weather != null) {
      buf.writeln(
        '날씨: ${weather.temperature.round()}도, ${weather.conditionKr}, '
        '습도 ${weather.humidity}%, 강수확률 ${weather.rainProbability}%',
      );
      if (weather.hourlyNote != null) {
        buf.writeln('시간별: ${weather.hourlyNote}');
      }
    }

    // 뉴스
    if (news.isNotEmpty) {
      buf.writeln('오늘 주요 뉴스:');
      for (var i = 0; i < news.length; i++) {
        buf.writeln('- ${news[i].title}');
      }
    }

    buf.writeln('\n위 정보를 기반으로 모닝콜 브리핑 스크립트를 만들어주세요.');
    return buf.toString();
  }

  /// 프로파일 업데이트용 프롬프트 생성
  String buildProfileUpdatePrompt({
    required UserProfile currentProfile,
    required List<BehaviorLog> recentLogs,
  }) {
    final logsStr = recentLogs.map((log) {
      return '- 세션 ${log.sessionId.substring(0, 8)}: '
          '${log.totalDurationSec}초, '
          '들은 섹션: ${log.sectionsHeard.entries.map((e) => '${e.key}(${e.value}초)').join(', ')}, '
          '건너뛴: ${log.sectionsSkipped.join(', ')}, '
          '완료: ${log.callCompleted}, '
          '요일: ${log.dayOfWeek}, '
          '응답: ${log.userResponse ?? "없음"}';
    }).join('\n');

    return '''아래 사용자의 최근 행동 로그를 분석해서 프로파일을 업데이트해줘.

현재 프로파일:
${const JsonEncoder.withIndent('  ').convert(currentProfile.toJson())}

최근 세션 로그:
$logsStr

분석 규칙:
1. briefingPace: 평균 통화시간이 60초 미만이면 'fast', 120초 이상이면 'slow'
2. sections.X.detailLevel: 해당 섹션 청취 시간이 짧으면 감소, 길면 증가 (1-5)
3. sections.X.skipRate: 건너뛴 비율 업데이트
4. toneDrift: 사용자 응답이 짧으면 +0.1 (더 간결하게), 길면 -0.1 (더 상세하게)
5. avgCallDurationSec: 최근 로그 평균값
6. recentFeedback: 사용자 응답 중 피드백 성격인 것만 추출 (최대 5개)

반드시 유효한 JSON만 반환해. 설명 없이 JSON 객체만.''';
  }
}
