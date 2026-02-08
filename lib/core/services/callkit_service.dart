import 'dart:async';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:uuid/uuid.dart';

/// CallKit 서비스: 네이티브 전화 수신 UI 표시
class CallKitService {
  static final CallKitService _instance = CallKitService._();
  factory CallKitService() => _instance;
  CallKitService._();

  String? _currentCallId;

  void Function()? onAccepted;
  void Function()? onDeclined;
  void Function()? onEnded;

  StreamSubscription? _eventSub;

  /// CallKit 이벤트 리스너 등록
  Future<void> initialize() async {
    _eventSub = FlutterCallkitIncoming.onEvent.listen(_handleEvent);
  }

  void _handleEvent(CallEvent? event) {
    if (event == null) return;

    switch (event.event) {
      case Event.actionCallAccept:
        onAccepted?.call();
        break;
      case Event.actionCallDecline:
        onDeclined?.call();
        break;
      case Event.actionCallEnded:
        onEnded?.call();
        break;
      default:
        break;
    }
  }

  /// 네이티브 전화 수신 UI 표시
  Future<void> showIncomingCall({
    String callerName = 'Goodmorning',
    String subtitle = '모닝콜',
  }) async {
    _currentCallId = const Uuid().v4();

    final params = CallKitParams(
      id: _currentCallId!,
      nameCaller: callerName,
      appName: 'Goodmorning',
      type: 0, // 0 = audio call
      textAccept: '수락',
      textDecline: '거절',
      duration: 30000, // 30초 후 자동 종료
      extra: <String, dynamic>{},
      headers: <String, dynamic>{},
      ios: const IOSParams(
        iconName: 'AppIcon',
        handleType: 'generic',
        supportsVideo: false,
        maximumCallGroups: 1,
        maximumCallsPerCallGroup: 1,
        audioSessionMode: 'voiceChat',
        audioSessionActive: true,
        audioSessionPreferredSampleRate: 24000,
        audioSessionPreferredIOBufferDuration: 0.005,
        ringtonePath: 'assets/sounds/ringtone.wav',
      ),
    );

    await FlutterCallkitIncoming.showCallkitIncoming(params);
  }

  /// 전화 종료
  Future<void> endCall() async {
    if (_currentCallId != null) {
      await FlutterCallkitIncoming.endCall(_currentCallId!);
      _currentCallId = null;
    }
  }

  /// 모든 전화 종료
  Future<void> endAllCalls() async {
    await FlutterCallkitIncoming.endAllCalls();
    _currentCallId = null;
  }

  Future<void> dispose() async {
    await _eventSub?.cancel();
    await endAllCalls();
  }
}
