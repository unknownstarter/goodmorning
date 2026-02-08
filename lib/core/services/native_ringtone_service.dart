import 'package:flutter/services.dart';

/// iOS 네이티브 벨소리 재생 서비스
/// MethodChannel을 통해 AVAudioPlayer로 실제 iOS 시스템 벨소리 재생
class NativeRingtoneService {
  static final NativeRingtoneService _instance = NativeRingtoneService._();
  factory NativeRingtoneService() => _instance;
  NativeRingtoneService._();

  static const _channel = MethodChannel('com.goodmorning/ringtone');

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  Future<void> play() async {
    try {
      await _channel.invokeMethod('playRingtone');
      _isPlaying = true;
    } catch (_) {
      // 네이티브 채널 실패 시 무시 (진동으로 대체)
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopRingtone');
    } catch (_) {
      // 무시
    }
    _isPlaying = false;
  }
}
