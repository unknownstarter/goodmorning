import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_models.dart';
import '../services/call_service.dart';

final callServiceProvider = Provider<CallService>((ref) {
  return CallService();
});

final callStateProvider = StateProvider<CallState>((ref) {
  return CallState.idle;
});

final currentSubtitleProvider = StateProvider<String>((ref) {
  return '';
});
