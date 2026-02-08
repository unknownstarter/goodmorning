import 'dart:convert';
import '../models/app_models.dart';
import 'llm_router_service.dart';
import 'user_profile_service.dart';
import 'prompt_builder_service.dart';

class SessionAnalyzerService {
  static final SessionAnalyzerService _instance = SessionAnalyzerService._();
  factory SessionAnalyzerService() => _instance;
  SessionAnalyzerService._();

  final _profileService = UserProfileService();
  final _llmRouter = LlmRouterService();
  final _promptBuilder = PromptBuilderService();

  /// 매 5세션마다 프로파일 업데이트 (비동기, 논블로킹)
  Future<void> analyzeIfNeeded() async {
    try {
      final sessionCount = await _profileService.getSessionCount();
      if (sessionCount == 0 || sessionCount % 5 != 0) return;

      final profile = await _profileService.getProfile();
      // 이미 이 세션 수에서 업데이트했으면 건너뛰기
      if (profile.sessionCount >= sessionCount) return;

      final logs = await _profileService.getRecentLogs(5);
      if (logs.isEmpty) return;

      final updatedProfile = await _analyzeWithLlm(profile, logs);
      if (updatedProfile != null) {
        await _profileService.saveProfile(
          updatedProfile.copyWith(
            sessionCount: sessionCount,
            lastUpdated: DateTime.now(),
          ),
        );
      } else {
        // LLM 실패 시 기본 통계만 업데이트
        await _profileService.saveProfile(
          _fallbackUpdate(profile, logs, sessionCount),
        );
      }
    } catch (_) {
      // 분석 실패는 무시 (논블로킹)
    }
  }

  /// LLM에게 로그 분석 요청 → 프로파일 업데이트 JSON 반환
  Future<UserProfile?> _analyzeWithLlm(
    UserProfile current,
    List<BehaviorLog> logs,
  ) async {
    if (_llmRouter.availableProviders.isEmpty) return null;

    final prompt = _promptBuilder.buildProfileUpdatePrompt(
      currentProfile: current,
      recentLogs: logs,
    );

    final result = await _llmRouter.generateText(
      systemPrompt: '당신은 사용자 행동 데이터를 분석하는 AI입니다. 유효한 JSON만 반환하세요.',
      userMessage: prompt,
      maxTokens: 512,
    );

    if (result == null) return null;

    try {
      // JSON 블록 추출 (```json...``` 래핑 대응)
      var cleaned = result.trim();
      if (cleaned.contains('```')) {
        final start = cleaned.indexOf('{');
        final end = cleaned.lastIndexOf('}');
        if (start >= 0 && end > start) {
          cleaned = cleaned.substring(start, end + 1);
        }
      }
      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      return UserProfile.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  /// LLM 없이 기본 통계만 업데이트
  UserProfile _fallbackUpdate(
    UserProfile profile,
    List<BehaviorLog> logs,
    int sessionCount,
  ) {
    if (logs.isEmpty) return profile.copyWith(sessionCount: sessionCount);

    // 평균 통화 시간 계산
    final totalDuration = logs.fold<int>(0, (sum, l) => sum + l.totalDurationSec);
    final avgDuration = totalDuration ~/ logs.length;

    // 브리핑 속도 자동 조절
    String pace = profile.briefingPace;
    if (avgDuration < 60) {
      pace = 'fast';
    } else if (avgDuration > 120) {
      pace = 'slow';
    }

    return profile.copyWith(
      avgCallDurationSec: avgDuration,
      briefingPace: pace,
      sessionCount: sessionCount,
      lastUpdated: DateTime.now(),
    );
  }
}
