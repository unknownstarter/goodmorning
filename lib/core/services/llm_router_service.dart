import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_models.dart';

class LlmRouterService {
  static final LlmRouterService _instance = LlmRouterService._();
  factory LlmRouterService() => _instance;
  LlmRouterService._();

  final Map<LlmProvider, String> _apiKeys = {};

  static const _timeout = Duration(seconds: 10);

  /// API 키 설정
  void setApiKey(LlmProvider provider, String key) {
    if (key.trim().isEmpty) {
      _apiKeys.remove(provider);
    } else {
      _apiKeys[provider] = key.trim();
    }
  }

  /// Gemini API 키 직접 접근
  String? get geminiApiKey => _apiKeys[LlmProvider.gemini];

  /// 사용 가능한 프로바이더 목록 (키가 있는 것만)
  List<LlmProvider> get availableProviders {
    const priority = [
      LlmProvider.gemini,
      LlmProvider.openai,
    ];
    return priority.where((p) => _apiKeys.containsKey(p)).toList();
  }

  /// 현재 활성 프로바이더 (가장 우선순위 높은 것)
  LlmProvider? get activeProvider =>
      availableProviders.isNotEmpty ? availableProviders.first : null;

  /// 우선순위대로 LLM에 요청, 실패 시 다음으로 폴백
  Future<String?> generateText({
    required String systemPrompt,
    required String userMessage,
    int maxTokens = 512,
  }) async {
    for (final provider in availableProviders) {
      try {
        final result = await _callProvider(
          provider,
          systemPrompt,
          userMessage,
          maxTokens,
        );
        if (result != null && result.isNotEmpty) return result;
      } catch (_) {
        // 다음 프로바이더로 폴백
      }
    }
    return null;
  }

  Future<String?> _callProvider(
    LlmProvider provider,
    String system,
    String user,
    int maxTokens,
  ) {
    return switch (provider) {
      LlmProvider.gemini => _callGemini(system, user, maxTokens),
      LlmProvider.openai => _callOpenAi(system, user, maxTokens),
      LlmProvider.local => Future.value(null),
    };
  }

  Future<String?> _callGemini(String system, String user, int maxTokens) async {
    final key = _apiKeys[LlmProvider.gemini];
    if (key == null) return null;

    final response = await http
        .post(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'system_instruction': {
              'parts': [
                {'text': system}
              ]
            },
            'contents': [
              {
                'parts': [
                  {'text': user}
                ]
              }
            ],
            'generationConfig': {
              'maxOutputTokens': maxTokens,
            },
          }),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = body['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;

    final content = candidates[0]['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null || parts.isEmpty) return null;

    return parts[0]['text'] as String?;
  }

  Future<String?> _callOpenAi(String system, String user, int maxTokens) async {
    final key = _apiKeys[LlmProvider.openai];
    if (key == null) return null;

    final response = await http
        .post(
          Uri.parse('https://api.openai.com/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $key',
          },
          body: jsonEncode({
            'model': 'gpt-4o-mini',
            'max_tokens': maxTokens,
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
          }),
        )
        .timeout(_timeout);

    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = body['choices'] as List?;
    if (choices == null || choices.isEmpty) return null;

    return choices[0]['message']['content'] as String?;
  }
}
