import 'dart:math';
import '../models/app_models.dart';
import 'calendar_service.dart';
import 'news_service.dart';
import 'reminder_service.dart';
import 'weather_service.dart';
import 'llm_router_service.dart';
import 'prompt_builder_service.dart';
import 'user_profile_service.dart';

class BriefingService {
  static final BriefingService _instance = BriefingService._();
  factory BriefingService() => _instance;
  BriefingService._();

  static final _rng = Random();

  final _calendarService = CalendarService();
  final _newsService = NewsService();
  final _reminderService = ReminderService();
  final _weatherService = WeatherService();
  final _llmRouter = LlmRouterService();
  final _promptBuilder = PromptBuilderService();
  final _profileService = UserProfileService();

  /// 간소화된 브리핑 생성 (오프라인 폴백 템플릿)
  Future<BriefingContent> generateBriefing({
    required UserPreferences preferences,
  }) async {
    final isFemale = preferences.gender == VoiceGender.female;
    final sections = <BriefingSection>[];

    // 1. 인사말
    sections.add(BriefingSection(
      type: 'greeting',
      text: _getGreeting(isFemale),
    ));

    // 2. 캘린더 일정
    if (preferences.sourceCalendar) {
      final events = await _calendarService.getTodayEvents();
      final text = _buildCalendarScript(isFemale, events);
      sections.add(BriefingSection(type: 'calendar', text: text));
    }

    // 3. 리마인더
    if (preferences.sourceReminder) {
      final reminders = await _reminderService.getTodayReminders();
      final text = _buildReminderScript(reminders);
      if (text.isNotEmpty) {
        sections.add(BriefingSection(type: 'reminder', text: text));
      }
    }

    // 4. 날씨
    if (preferences.sourceWeather) {
      final weather = await _weatherService.getWeather();
      final text = _buildWeatherScript(isFemale, weather);
      sections.add(BriefingSection(type: 'weather', text: text));
    }

    // 5. 뉴스
    if (preferences.sourceNews) {
      final news = await _newsService.getTopHeadlines(limit: 3);
      final text = _buildNewsScript(news);
      if (text.isNotEmpty) {
        sections.add(BriefingSection(type: 'news', text: text));
      }
    }

    // 6. 마무리
    sections.add(BriefingSection(
      type: 'closing',
      text: _getClosing(isFemale),
    ));

    final fullScript = sections.map((s) => s.text).join(' ');

    return BriefingContent(
      fullScript: fullScript,
      sections: sections,
      generatedAt: DateTime.now(),
    );
  }

  // --- 인사말 ---

  String _getGreeting(bool isFemale) {
    final hour = DateTime.now().hour;
    final isMorning = hour < 12;

    final greetings = isMorning
        ? [
            '좋은 아침이에요! 잘 주무셨어요? 오늘 하루 알려드릴게요.',
            '안녕하세요! 좋은 아침이에요. 자, 오늘 일정 볼게요.',
            '좋은 아침이에요! 오늘 뭐가 있나 알려드릴게요.',
            '안녕하세요! 자, 오늘 하루 같이 준비해봐요.',
          ]
        : [
            '안녕하세요! 오늘 남은 일정 정리해드릴게요.',
            '좋은 하루 보내고 계시죠? 남은 거 알려드릴게요.',
          ];
    return greetings[_rng.nextInt(greetings.length)];
  }

  // --- 캘린더 ---

  String _buildCalendarScript(bool isFemale, List<CalendarEvent> events) {
    if (events.isEmpty) {
      final texts = [
        '오늘은 따로 잡힌 일정이 없어요. 여유롭게 보내세요!',
        '오늘은 일정이 비어있네요. 편한 하루 되세요.',
      ];
      return texts[_rng.nextInt(texts.length)];
    }

    final buf = StringBuffer();
    final intros = ['음, 오늘 일정 볼게요.', '자, 오늘 일정이에요.', '오늘 뭐가 있나 보면요.'];
    buf.write(intros[_rng.nextInt(intros.length)]);
    buf.write(' ');

    for (int i = 0; i < events.length && i < 4; i++) {
      final e = events[i];
      if (i > 0) {
        final connectors = [' 그리고 ', ' 아 그리고 ', ' 또 '];
        buf.write(connectors[_rng.nextInt(connectors.length)]);
      }
      if (e.isAllDay) {
        buf.write('${e.title} 종일 있어요.');
      } else {
        final time = _naturalTime(e.start);
        final prefix = i == 0 ? '먼저 ' : '';
        buf.write('$prefix$time에 ${e.title}이 있어요.');
      }
    }

    if (events.length > 4) {
      buf.write(' 외 ${events.length - 4}건이 더 있어요.');
    }

    if (events.length >= 3) {
      buf.write(' 오늘 좀 바쁘시겠네요.');
    }

    return buf.toString();
  }

  String _naturalTime(DateTime dt) {
    final h = dt.hour;
    final m = dt.minute;

    String period;
    int displayHour;
    if (h < 12) {
      period = h < 6 ? '새벽' : '오전';
      displayHour = h == 0 ? 12 : h;
    } else {
      period = h < 18 ? '오후' : '저녁';
      displayHour = h == 12 ? 12 : h - 12;
    }

    if (m == 0) return '$period $displayHour시';
    if (m == 30) return '$period $displayHour시 반';
    return '$period $displayHour시 $m분';
  }

  // --- 날씨 ---

  String _buildWeatherScript(bool isFemale, WeatherData? weather) {
    if (weather == null) return '날씨 정보를 가져올 수 없었어요.';

    final buf = StringBuffer();
    final temp = weather.temperature.round();

    final intros = ['아 그리고 날씨는요,', '근데 날씨 얘기하면,', '밖에 날씨는요,'];
    buf.write(intros[_rng.nextInt(intros.length)]);
    buf.write(' 지금 밖에 $temp도래요. 하늘은 ${weather.conditionKr}이에요.');

    if (weather.rainProbability > 50) {
      buf.write(' 우산 꼭 챙기세요.');
    } else if (temp < 5) {
      buf.write(' 많이 추우니 따뜻하게 입으세요.');
    } else if (temp > 30) {
      buf.write(' 오늘 더우니 수분 보충 잘 하세요.');
    }

    if (weather.hourlyNote != null) {
      buf.write(' ${weather.hourlyNote}.');
    }

    return buf.toString();
  }

  // --- 리마인더 ---

  String _buildReminderScript(List<ReminderItem> reminders) {
    if (reminders.isEmpty) return '';

    final buf = StringBuffer();
    final intros = ['아 참, 리마인더도 있어요.', '할 일도 있는데요,', '오늘 해야 할 거도 알려드릴게요.'];
    buf.write(intros[_rng.nextInt(intros.length)]);
    buf.write(' ');

    for (int i = 0; i < reminders.length && i < 4; i++) {
      final r = reminders[i];
      if (i > 0) {
        final connectors = [' 그리고 ', ' 또 '];
        buf.write(connectors[_rng.nextInt(connectors.length)]);
      }
      buf.write(r.title);
      if (r.dueDate != null) {
        buf.write(' ${_naturalTime(r.dueDate!)}까지');
      }
      buf.write('.');
    }

    if (reminders.length > 4) {
      buf.write(' 외 ${reminders.length - 4}건 더 있어요.');
    }

    return buf.toString();
  }

  // --- 뉴스 ---

  String _buildNewsScript(List<NewsItem> news) {
    if (news.isEmpty) return '';

    final buf = StringBuffer();
    final intros = ['오늘 주요 뉴스도 알려드릴게요.', '뉴스도 간단히 전해드릴게요.', '오늘 뉴스 보면요,'];
    buf.write(intros[_rng.nextInt(intros.length)]);
    buf.write(' ');

    for (int i = 0; i < news.length; i++) {
      if (i > 0) {
        final connectors = [' 그리고 ', ' 또 '];
        buf.write(connectors[_rng.nextInt(connectors.length)]);
      }
      buf.write(news[i].title);
      buf.write('.');
    }

    return buf.toString();
  }

  // --- 마무리 ---

  String _getClosing(bool isFemale) {
    final closings = [
      '자, 오늘도 좋은 하루 보내세요! 화이팅이에요.',
      '네, 그럼 오늘도 힘내세요! 좋은 하루 되세요.',
      '오늘 하루도 응원할게요!',
    ];
    return closings[_rng.nextInt(closings.length)];
  }

  /// LLM 라우터를 사용한 자연스러운 브리핑 생성
  Future<BriefingContent?> generateWithLlm({
    required UserPreferences preferences,
  }) async {
    if (_llmRouter.availableProviders.isEmpty) return null;

    try {
      final events = preferences.sourceCalendar
          ? await _calendarService.getTodayEvents()
          : <CalendarEvent>[];
      final reminders = preferences.sourceReminder
          ? await _reminderService.getTodayReminders()
          : <ReminderItem>[];
      final news = preferences.sourceNews
          ? await _newsService.getTopHeadlines(limit: 3)
          : <NewsItem>[];
      final weather =
          preferences.sourceWeather ? await _weatherService.getWeather() : null;

      final now = DateTime.now();
      final timeOfDay =
          now.hour < 12 ? '아침' : (now.hour < 18 ? '오후' : '저녁');

      final profile = await _profileService.getProfile();

      final systemPrompt = _promptBuilder.buildBriefingPrompt(
        gender: preferences.gender,
        profile: profile,
        timeOfDay: timeOfDay,
      );

      final userMessage = _promptBuilder.buildBriefingUserMessage(
        events: events,
        reminders: reminders,
        news: news,
        weather: weather,
        profile: profile,
      );

      final script = await _llmRouter.generateText(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        maxTokens: 512,
      );

      if (script == null || script.isEmpty) return null;

      return BriefingContent(
        fullScript: script,
        sections: [BriefingSection(type: 'full', text: script)],
        generatedAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}
