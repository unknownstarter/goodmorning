import 'dart:async';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:vibration/vibration.dart';
import '../models/app_models.dart';
import 'briefing_service.dart';
import 'calendar_service.dart';
import 'gemini_live_service.dart';
import 'native_ringtone_service.dart';
import 'news_service.dart';
import 'prompt_builder_service.dart';
import 'reminder_service.dart';
import 'tts_service.dart';
import 'stt_service.dart';
import 'user_profile_service.dart';
import 'session_analyzer_service.dart';
import 'weather_service.dart';

class CallService {
  static final CallService _instance = CallService._();
  factory CallService() => _instance;
  CallService._();

  final _geminiLive = GeminiLiveService();
  final _tts = TtsService();
  final _stt = SttService();
  final _briefing = BriefingService();
  final _ringtone = NativeRingtoneService();
  final _profileService = UserProfileService();
  final _sessionAnalyzer = SessionAnalyzerService();
  final _promptBuilder = PromptBuilderService();
  final _calendarService = CalendarService();
  final _reminderService = ReminderService();
  final _newsService = NewsService();
  final _weatherService = WeatherService();

  static const _audioChannel = MethodChannel('com.goodmorning/audio');

  CallState _state = CallState.idle;
  CallState get state => _state;

  void Function(CallState state)? onStateChanged;
  void Function(String text)? onSpeakingText;
  void Function(String text)? onUserSpeech;

  Timer? _vibrationTimer;
  Completer<void>? _activeCompleter;

  // 오프라인 폴백용
  Timer? _silenceTimer;
  int _silenceCount = 0;
  static const _maxSilenceRetries = 2;

  // 세션 추적
  String? _sessionId;
  DateTime? _sessionStartTime;
  final Map<String, int> _sectionsHeard = {};
  final List<String> _sectionsSkipped = [];
  String? _lastUserResponse;
  bool _callCompleted = false;

  // Gemini Live 스트림 구독
  StreamSubscription<Uint8List>? _audioSub;
  StreamSubscription<String>? _transcriptSub;
  StreamSubscription<String>? _inputTranscriptSub;
  StreamSubscription<void>? _turnCompleteSub;

  void _setState(CallState newState) {
    _state = newState;
    onStateChanged?.call(newState);
  }

  Future<void> startRinging() async {
    _setState(CallState.ringing);

    _vibrationTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: 500, amplitude: 200);
      }
    });

    await _ringtone.play();
  }

  Future<void> acceptCall(UserPreferences preferences) async {
    await _stopRinging();
    await Future.delayed(const Duration(milliseconds: 600));

    // 세션 추적 시작
    _sessionId = const Uuid().v4();
    _sessionStartTime = DateTime.now();
    _sectionsHeard.clear();
    _sectionsSkipped.clear();
    _lastUserResponse = null;
    _callCompleted = false;

    _setState(CallState.connecting);
    onSpeakingText?.call('잠시만요, 오늘 정보를 가져오고 있어요...');

    // Gemini Live 사용 가능하면 실시간 대화 모드
    if (_geminiLive.hasApiKey) {
      final success = await _startGeminiLiveCall(preferences);
      if (success) return;
      // 실패 시 폴백
    }

    // 오프라인 폴백: 기존 TTS+STT 방식
    await _startFallbackCall(preferences);
  }

  /// Gemini Live 실시간 양방향 대화
  Future<bool> _startGeminiLiveCall(UserPreferences preferences) async {
    try {
      // 데이터 수집 (병렬)
      final results = await Future.wait([
        preferences.sourceCalendar
            ? _calendarService.getTodayEvents()
            : Future.value(<CalendarEvent>[]),
        preferences.sourceReminder
            ? _reminderService.getTodayReminders()
            : Future.value(<ReminderItem>[]),
        preferences.sourceNews
            ? _newsService.getTopHeadlines(limit: 3)
            : Future.value(<NewsItem>[]),
        preferences.sourceWeather
            ? _weatherService.getWeather()
            : Future.value(null),
        _profileService.getProfile(),
      ]);

      final events = results[0] as List<CalendarEvent>;
      final reminders = results[1] as List<ReminderItem>;
      final news = results[2] as List<NewsItem>;
      final weather = results[3] as WeatherData?;
      final profile = results[4] as UserProfile;

      final now = DateTime.now();
      final timeOfDay =
          now.hour < 12 ? '아침' : (now.hour < 18 ? '오후' : '저녁');

      // 시스템 프롬프트 구성
      final systemPrompt = _promptBuilder.buildBriefingPrompt(
        gender: preferences.gender,
        profile: profile,
        timeOfDay: timeOfDay,
      );

      // 브리핑 데이터를 사용자 메시지로 구성
      final dataMessage = _promptBuilder.buildBriefingUserMessage(
        events: events,
        reminders: reminders,
        news: news,
        weather: weather,
        profile: profile,
      );

      // Gemini Live 연결
      final connected = await _geminiLive.connect(
        voice: preferences.gender,
        systemInstruction: systemPrompt,
      );

      if (!connected) return false;

      _setState(CallState.active);

      // 스트림 구독
      _transcriptSub = _geminiLive.transcriptStream.listen((text) {
        if (_state == CallState.active) {
          onSpeakingText?.call(text);
        }
      });

      _inputTranscriptSub = _geminiLive.inputTranscriptStream.listen((text) {
        if (_state == CallState.active) {
          _lastUserResponse = text;
          onUserSpeech?.call(text);
        }
      });

      _audioSub = _geminiLive.audioOutputStream.listen((pcmData) {
        // PCM 24kHz → 네이티브 재생 (MethodChannel)
        _playPcmAudio(pcmData);
      });

      _turnCompleteSub = _geminiLive.turnCompleteStream.listen((_) {
        // 턴 완료 시 마이크 입력 시작
        _startMicrophoneCapture();
      });

      _geminiLive.onDisconnected = () {
        if (_state == CallState.active) {
          _callCompleted = true;
          _setState(CallState.ended);
          _logSessionBehavior();
        }
      };

      // 브리핑 데이터 전송 → AI가 음성으로 브리핑 시작
      _geminiLive.sendText(dataMessage);

      return true;
    } catch (_) {
      return false;
    }
  }

  /// PCM 24kHz 오디오를 네이티브에서 재생
  Future<void> _playPcmAudio(Uint8List pcmData) async {
    try {
      await _audioChannel.invokeMethod('playPcm', {
        'data': pcmData,
        'sampleRate': 24000,
      });
    } on MissingPluginException {
      // 네이티브 플러그인 미등록 시 무시
    }
  }

  /// 마이크 캡처 시작 → PCM 16kHz로 Gemini Live에 전송
  Future<void> _startMicrophoneCapture() async {
    try {
      await _audioChannel.invokeMethod('startCapture', {
        'sampleRate': 16000,
      });
      // 네이티브에서 com.goodmorning/audio의 'audioData' 콜백으로 PCM 청크 전달
      _audioChannel.setMethodCallHandler((call) async {
        if (call.method == 'audioData' && _state == CallState.active) {
          final data = call.arguments as Uint8List;
          _geminiLive.sendAudio(data);
        }
      });
    } on MissingPluginException {
      // 네이티브 미등록 시 무시 (시뮬레이터 등)
    }
  }

  Future<void> _stopMicrophoneCapture() async {
    try {
      await _audioChannel.invokeMethod('stopCapture');
    } on MissingPluginException {
      // 무시
    }
  }

  /// 오프라인 폴백: 기존 TTS+STT 방식
  Future<void> _startFallbackCall(UserPreferences preferences) async {
    _silenceCount = 0;
    await _tts.configureForGender(preferences.gender);

    _tts.prewarmEdgeTts();

    // LLM 브리핑 시도 → 실패 시 로컬 템플릿 폴백
    BriefingContent? briefing = await _briefing.generateWithLlm(
      preferences: preferences,
    );
    briefing ??= await _briefing.generateBriefing(
      preferences: preferences,
    );

    _setState(CallState.active);

    for (final section in briefing.sections) {
      if (_state == CallState.ended) break;

      onSpeakingText?.call(section.text);

      final completer = Completer<void>();
      _activeCompleter = completer;
      _tts.onComplete = () {
        if (!completer.isCompleted) completer.complete();
      };
      await _tts.speak(section.text);
      await completer.future;

      if (_state == CallState.ended) break;
      await Future.delayed(const Duration(milliseconds: 800));
    }

    // 사용자 반응 대기
    if (_state != CallState.ended) {
      const prompt = '더 궁금하신 거 있으세요?';
      onSpeakingText?.call(prompt);

      final c = Completer<void>();
      _activeCompleter = c;
      _tts.onComplete = () {
        if (!c.isCompleted) c.complete();
      };
      await _tts.speak(prompt);
      await c.future;

      await _startFallbackListening();
    }
  }

  Future<void> _startFallbackListening() async {
    if (!_stt.isAvailable) await _stt.initialize();
    if (!_stt.isAvailable) {
      _silenceTimer = Timer(const Duration(seconds: 5), () => _closeFallbackCall());
      return;
    }

    _stt.onResult = (text, isFinal) {
      onUserSpeech?.call(text);
      if (isFinal && text.isNotEmpty) {
        _silenceTimer?.cancel();
        _silenceCount = 0;
        _lastUserResponse = text;
        _closeFallbackCall();
      }
    };

    _stt.onListeningDone = () {
      if (_state == CallState.active) {
        _silenceCount++;
        if (_silenceCount >= _maxSilenceRetries) {
          _closeFallbackCall();
        } else {
          onSpeakingText?.call('듣고 있어요...');
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_state == CallState.active) _stt.startListening();
          });
        }
      }
    };

    await _stt.startListening();
  }

  Future<void> _closeFallbackCall() async {
    if (_state == CallState.ended) return;
    _callCompleted = true;

    const closing = '자, 오늘도 좋은 하루 보내세요! 화이팅이에요.';
    onSpeakingText?.call(closing);

    final c = Completer<void>();
    _activeCompleter = c;
    _tts.onComplete = () {
      if (!c.isCompleted) c.complete();
    };
    await _tts.speak(closing);
    await c.future;
    await Future.delayed(const Duration(seconds: 1));
    _setState(CallState.ended);
    _logSessionBehavior();
  }

  Future<void> rejectCall() async {
    await _stopRinging();
    _setState(CallState.idle);
  }

  Future<void> endCall() async {
    _silenceTimer?.cancel();
    if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
      _activeCompleter!.complete();
    }
    _activeCompleter = null;

    // Gemini Live 정리
    await _audioSub?.cancel();
    await _transcriptSub?.cancel();
    await _inputTranscriptSub?.cancel();
    await _turnCompleteSub?.cancel();
    await _geminiLive.disconnect();
    await _stopMicrophoneCapture();

    // 기존 TTS/STT 정리
    await _tts.stop();
    await _stt.stopListening();
    await _stopRinging();

    _callCompleted = true;
    _setState(CallState.ended);
    _logSessionBehavior();
  }

  Future<void> _stopRinging() async {
    _vibrationTimer?.cancel();
    _vibrationTimer = null;
    await _ringtone.stop();
    Vibration.cancel();
  }

  /// 세션 행동 로그 기록 + 분석 트리거
  void _logSessionBehavior() {
    if (_sessionId == null || _sessionStartTime == null) return;
    final sessionId = _sessionId!;
    _sessionId = null;

    final now = DateTime.now();
    final totalDuration = now.difference(_sessionStartTime!).inSeconds;

    final log = BehaviorLog(
      sessionId: sessionId,
      timestamp: now,
      totalDurationSec: totalDuration,
      sectionsHeard: Map.of(_sectionsHeard),
      sectionsSkipped: List.of(_sectionsSkipped),
      userResponse: _lastUserResponse,
      callCompleted: _callCompleted,
      dayOfWeek: now.weekday,
      alarmTime:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
    );

    _profileService.logBehavior(log).then((_) {
      _sessionAnalyzer.analyzeIfNeeded();
    }).catchError((_) {});
  }

  void dispose() {
    _vibrationTimer?.cancel();
    _silenceTimer?.cancel();
    _tts.dispose();
  }
}
