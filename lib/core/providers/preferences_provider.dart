import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../models/app_models.dart';
import 'alarm_provider.dart';

final userPreferencesProvider =
    NotifierProvider<UserPreferencesNotifier, UserPreferences>(
  UserPreferencesNotifier.new,
);

class UserPreferencesNotifier extends Notifier<UserPreferences> {
  @override
  UserPreferences build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return UserPreferences(
      voiceGender: prefs.getString(AppConstants.keyVoiceGender) ??
          // 기존 persona_type 마이그레이션: male persona면 male로 변환
          _migratePersonaToGender(prefs.getString('persona_type')) ??
          AppConstants.defaultVoiceGender,
      sourceCalendar: prefs.getBool(AppConstants.keySourceCalendar) ?? true,
      sourceWeather: prefs.getBool(AppConstants.keySourceWeather) ?? true,
      sourceNews: prefs.getBool(AppConstants.keySourceNews) ?? true,
      sourceReminder: prefs.getBool(AppConstants.keySourceReminder) ?? true,
    );
  }

  /// 기존 PersonaType → VoiceGender 마이그레이션
  static String? _migratePersonaToGender(String? personaType) {
    if (personaType == null) return null;
    const malePersonas = ['boyfriend', 'dad', 'boss'];
    return malePersonas.contains(personaType) ? 'male' : 'female';
  }

  Future<void> setVoiceGender(VoiceGender gender) async {
    state = state.copyWith(voiceGender: gender.name);
    await _save();
  }

  Future<void> setSourceCalendar(bool value) async {
    state = state.copyWith(sourceCalendar: value);
    await _save();
  }

  Future<void> setSourceWeather(bool value) async {
    state = state.copyWith(sourceWeather: value);
    await _save();
  }

  Future<void> setSourceNews(bool value) async {
    state = state.copyWith(sourceNews: value);
    await _save();
  }

  Future<void> setSourceReminder(bool value) async {
    state = state.copyWith(sourceReminder: value);
    await _save();
  }

  Future<void> setGeminiApiKey(String key) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.keyGeminiApiKey, key.trim());
  }

  String get geminiApiKey {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getString(AppConstants.keyGeminiApiKey) ?? '';
  }

  Future<void> setOpenAiApiKey(String key) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.keyOpenAiApiKey, key.trim());
  }

  String get openAiApiKey {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getString(AppConstants.keyOpenAiApiKey) ?? '';
  }

  Future<void> _save() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.keyVoiceGender, state.voiceGender);
    await prefs.setBool(AppConstants.keySourceCalendar, state.sourceCalendar);
    await prefs.setBool(AppConstants.keySourceWeather, state.sourceWeather);
    await prefs.setBool(AppConstants.keySourceNews, state.sourceNews);
    await prefs.setBool(AppConstants.keySourceReminder, state.sourceReminder);
  }
}

final onboardingCompleteProvider = Provider<bool>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  return prefs.getBool(AppConstants.keyOnboardingComplete) ?? false;
});

final geminiApiKeyProvider = Provider<String>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  return prefs.getString(AppConstants.keyGeminiApiKey) ?? '';
});

final openAiApiKeyProvider = Provider<String>((ref) {
  final prefs = ref.read(sharedPreferencesProvider);
  return prefs.getString(AppConstants.keyOpenAiApiKey) ?? '';
});
