import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/app_models.dart';

/// Gemini Live API (BidiGenerateContent) WebSocket 서비스
/// 양방향 실시간 오디오 스트리밍으로 AI와 음성 대화
class GeminiLiveService {
  static final GeminiLiveService _instance = GeminiLiveService._();
  factory GeminiLiveService() => _instance;
  GeminiLiveService._();

  static const _model = 'models/gemini-2.5-flash-native-audio-preview-12-2025';
  static const _wsBaseUrl =
      'wss://generativelanguage.googleapis.com/ws/'
      'google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent';

  WebSocket? _ws;
  String? _apiKey;
  bool _isConnected = false;
  bool _setupComplete = false;

  final _audioController = StreamController<Uint8List>.broadcast();
  final _transcriptController = StreamController<String>.broadcast();
  final _inputTranscriptController = StreamController<String>.broadcast();
  final _turnCompleteController = StreamController<void>.broadcast();

  /// 수신 오디오 스트림 (PCM 24kHz 16-bit mono LE)
  Stream<Uint8List> get audioOutputStream => _audioController.stream;

  /// AI 출력 트랜스크립션 (자막)
  Stream<String> get transcriptStream => _transcriptController.stream;

  /// 사용자 입력 트랜스크립션
  Stream<String> get inputTranscriptStream => _inputTranscriptController.stream;

  /// 턴 완료 이벤트
  Stream<void> get turnCompleteStream => _turnCompleteController.stream;

  bool get isConnected => _isConnected && _setupComplete;

  void Function()? onDisconnected;
  void Function(bool interrupted)? onInterrupted;

  void setApiKey(String key) => _apiKey = key;
  bool get hasApiKey => _apiKey != null && _apiKey!.isNotEmpty;

  /// WebSocket 연결 + Setup
  Future<bool> connect({
    required VoiceGender voice,
    required String systemInstruction,
  }) async {
    if (_apiKey == null || _apiKey!.isEmpty) return false;

    try {
      final url = '$_wsBaseUrl?key=$_apiKey';
      _ws = await WebSocket.connect(url).timeout(
        const Duration(seconds: 10),
      );

      _isConnected = true;
      _setupComplete = false;

      // Setup 메시지 전송
      final voiceName = voice == VoiceGender.female ? 'Aoede' : 'Puck';
      final setup = {
        'setup': {
          'model': _model,
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {
                  'voiceName': voiceName,
                }
              }
            },
          },
          'systemInstruction': {
            'parts': [
              {'text': systemInstruction}
            ]
          },
          'outputAudioTranscription': {},
          'inputAudioTranscription': {},
        }
      };

      _ws!.add(jsonEncode(setup));

      // 수신 리스너 설정
      _ws!.listen(
        _handleMessage,
        onDone: _handleClose,
        onError: (_) => _handleClose(),
      );

      // setupComplete 대기 (최대 10초)
      final completer = Completer<bool>();
      Timer? timeout;
      timeout = Timer(const Duration(seconds: 10), () {
        if (!completer.isCompleted) completer.complete(false);
      });

      // setupComplete를 한번만 기다리는 간단한 대기
      late StreamSubscription sub;
      sub = _turnCompleteController.stream.listen((_) {
        // setupComplete 시 _setupComplete가 true로 설정됨
      });

      // 폴링으로 setupComplete 확인
      Timer.periodic(const Duration(milliseconds: 100), (timer) {
        if (_setupComplete) {
          timer.cancel();
          timeout?.cancel();
          sub.cancel();
          if (!completer.isCompleted) completer.complete(true);
        }
        if (!_isConnected) {
          timer.cancel();
          timeout?.cancel();
          sub.cancel();
          if (!completer.isCompleted) completer.complete(false);
        }
      });

      return await completer.future;
    } catch (_) {
      _isConnected = false;
      return false;
    }
  }

  /// 오디오 청크 전송 (마이크 → PCM 16kHz 16-bit mono LE)
  void sendAudio(Uint8List pcmChunk) {
    if (!isConnected || _ws == null) return;

    _ws!.add(jsonEncode({
      'realtimeInput': {
        'mediaChunks': [
          {
            'mimeType': 'audio/pcm;rate=16000',
            'data': base64Encode(pcmChunk),
          }
        ]
      }
    }));
  }

  /// 텍스트 메시지 전송 (브리핑 데이터 등)
  void sendText(String text) {
    if (!isConnected || _ws == null) return;

    _ws!.add(jsonEncode({
      'clientContent': {
        'turns': [
          {
            'role': 'user',
            'parts': [
              {'text': text}
            ]
          }
        ],
        'turnComplete': true,
      }
    }));
  }

  /// 연결 종료
  Future<void> disconnect() async {
    _isConnected = false;
    _setupComplete = false;
    await _ws?.close();
    _ws = null;
  }

  void _handleMessage(dynamic data) {
    try {
      final msg = jsonDecode(data as String) as Map<String, dynamic>;

      // setupComplete
      if (msg.containsKey('setupComplete')) {
        _setupComplete = true;
        return;
      }

      // serverContent
      if (msg.containsKey('serverContent')) {
        final content = msg['serverContent'] as Map<String, dynamic>;

        // 인터럽트
        if (content['interrupted'] == true) {
          onInterrupted?.call(true);
          return;
        }

        // 오디오 데이터
        if (content['modelTurn'] != null) {
          final parts =
              (content['modelTurn']['parts'] as List<dynamic>?) ?? [];
          for (final part in parts) {
            final partMap = part as Map<String, dynamic>;
            if (partMap['inlineData'] != null) {
              final inlineData = partMap['inlineData'] as Map<String, dynamic>;
              final b64 = inlineData['data'] as String?;
              if (b64 != null && b64.isNotEmpty) {
                _audioController.add(base64Decode(b64));
              }
            }
          }
        }

        // 출력 트랜스크립션 (자막)
        if (content['outputTranscription'] != null) {
          final text =
              (content['outputTranscription'] as Map<String, dynamic>)['text']
                  as String?;
          if (text != null && text.isNotEmpty) {
            _transcriptController.add(text);
          }
        }

        // 입력 트랜스크립션
        if (content['inputTranscription'] != null) {
          final text =
              (content['inputTranscription'] as Map<String, dynamic>)['text']
                  as String?;
          if (text != null && text.isNotEmpty) {
            _inputTranscriptController.add(text);
          }
        }

        // 턴 완료
        if (content['turnComplete'] == true) {
          _turnCompleteController.add(null);
        }
      }

      // goAway (세션 종료 예고)
      if (msg.containsKey('goAway')) {
        // 곧 종료될 예정 → 정리
      }
    } catch (_) {
      // JSON 파싱 실패 무시
    }
  }

  void _handleClose() {
    _isConnected = false;
    _setupComplete = false;
    _ws = null;
    onDisconnected?.call();
  }

  Future<void> dispose() async {
    await disconnect();
    await _audioController.close();
    await _transcriptController.close();
    await _inputTranscriptController.close();
    await _turnCompleteController.close();
  }
}
