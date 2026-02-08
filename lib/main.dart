import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/constants/app_constants.dart';
import 'core/models/app_models.dart';
import 'core/providers/alarm_provider.dart';
import 'core/services/notification_service.dart';
import 'core/services/tts_service.dart';
import 'core/services/stt_service.dart';
import 'core/services/user_profile_service.dart';
import 'core/services/gemini_live_service.dart';
import 'core/services/llm_router_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.dark,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // 서비스 초기화 (병렬)
  final prefs = await SharedPreferences.getInstance();
  await Future.wait([
    NotificationService().initialize(),
    TtsService().initialize(),
    SttService().initialize(),
    UserProfileService().init(),
  ]);

  // 저장된 API 키 로드
  final geminiKey = prefs.getString(AppConstants.keyGeminiApiKey) ?? '';
  if (geminiKey.isNotEmpty) {
    TtsService().setGeminiKey(geminiKey);
    GeminiLiveService().setApiKey(geminiKey);
    LlmRouterService().setApiKey(LlmProvider.gemini, geminiKey);
  }

  final openAiKey = prefs.getString(AppConstants.keyOpenAiApiKey) ?? '';
  if (openAiKey.isNotEmpty) {
    LlmRouterService().setApiKey(LlmProvider.openai, openAiKey);
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const GoodmorningApp(),
    ),
  );
}
