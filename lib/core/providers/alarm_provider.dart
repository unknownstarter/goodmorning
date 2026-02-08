import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/app_models.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main');
});

final alarmSettingsProvider =
    NotifierProvider<AlarmSettingsNotifier, AlarmSettings>(
  AlarmSettingsNotifier.new,
);

class AlarmSettingsNotifier extends Notifier<AlarmSettings> {
  @override
  AlarmSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return AlarmSettings(
      hour: prefs.getInt(AppConstants.keyAlarmHour) ??
          AppConstants.defaultAlarmHour,
      minute: prefs.getInt(AppConstants.keyAlarmMinute) ??
          AppConstants.defaultAlarmMinute,
      enabled: prefs.getBool(AppConstants.keyAlarmEnabled) ?? false,
      repeatDays: _loadRepeatDays(prefs),
    );
  }

  List<int> _loadRepeatDays(SharedPreferences prefs) {
    final json = prefs.getString(AppConstants.keyRepeatDays);
    if (json == null) return [1, 2, 3, 4, 5];
    return (jsonDecode(json) as List).cast<int>();
  }

  Future<void> setTime(int hour, int minute) async {
    state = state.copyWith(hour: hour, minute: minute);
    await _save();
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(enabled: enabled);
    await _save();
  }

  Future<void> toggleDay(int day) async {
    final days = List<int>.from(state.repeatDays);
    if (days.contains(day)) {
      days.remove(day);
    } else {
      days.add(day);
      days.sort();
    }
    state = state.copyWith(repeatDays: days);
    await _save();
  }

  Future<void> _save() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(AppConstants.keyAlarmHour, state.hour);
    await prefs.setInt(AppConstants.keyAlarmMinute, state.minute);
    await prefs.setBool(AppConstants.keyAlarmEnabled, state.enabled);
    await prefs.setString(AppConstants.keyRepeatDays, state.repeatDaysJson);
  }
}
