import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/app_models.dart';
import 'edge_tts_service.dart';

enum TtsEngine { edge, openai, onDevice }
enum TtsState { idle, loading, playing, paused }

/// TTS 서비스 (오프라인 폴백용)
/// 우선순위: Edge TTS → OpenAI TTS → flutter_tts
class TtsService {
  static final TtsService _instance = TtsService._();
  factory TtsService() => _instance;
  TtsService._();

  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final EdgeTtsService _edgeTts = EdgeTtsService();

  TtsState _state = TtsState.idle;
  TtsState get state => _state;

  String? _openaiApiKey;
  String _openaiVoice = 'nova';
  double _openaiSpeed = 0.95;

  void Function(String text)? onSpeak;
  void Function()? onComplete;

  Future<void> initialize() async {
    await _flutterTts.setSharedInstance(true);
    await _flutterTts.setIosAudioCategory(
      IosTextToSpeechAudioCategory.playback,
      [
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
      ],
      IosTextToSpeechAudioMode.voicePrompt,
    );
    await _flutterTts.setLanguage('ko-KR');
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setVolume(1.0);

    _flutterTts.setCompletionHandler(() {
      _state = TtsState.idle;
      onComplete?.call();
    });
    _flutterTts.setCancelHandler(() => _state = TtsState.idle);
    _flutterTts.setErrorHandler((_) => _state = TtsState.idle);

    _audioPlayer.onPlayerComplete.listen((_) {
      _state = TtsState.idle;
      onComplete?.call();
    });
  }

  void setOpenAIKey(String key) {
    _openaiApiKey = key;
  }

  void setGeminiKey(String key) {
    // Gemini TTS 삭제됨 — Gemini Live가 대체
  }

  /// 성별에 맞는 음성 설정
  Future<void> configureForGender(VoiceGender gender) async {
    final isMale = gender == VoiceGender.male;

    // Edge TTS 설정 (무료)
    _edgeTts.configure(
      voice: isMale ? 'ko-KR-InJoonNeural' : 'ko-KR-SunHiNeural',
      rate: '-5%',
    );

    // OpenAI 설정
    _openaiVoice = isMale ? 'echo' : 'nova';
    _openaiSpeed = 0.95;

    // On-device 설정 (offline fallback)
    await _flutterTts.setSpeechRate(0.45);

    final voices = await _flutterTts.getVoices as List<dynamic>;
    final koreanVoices = voices
        .where((v) => (v['locale'] as String?)?.startsWith('ko') == true)
        .toList();
    if (koreanVoices.isEmpty) return;

    final targetName = isMale ? 'Minsu' : 'Yuna';
    final match = koreanVoices.where(
      (v) => (v['name'] as String?)?.contains(targetName) == true,
    );
    if (match.isNotEmpty) {
      await _flutterTts.setVoice({
        'name': match.first['name'] as String,
        'locale': match.first['locale'] as String,
      });
    }
  }

  /// Edge TTS WebSocket 미리 연결
  Future<void> prewarmEdgeTts() async {
    await _edgeTts.prewarm();
  }

  /// 텍스트를 음성으로 재생
  /// 우선순위: Edge TTS → OpenAI TTS → on-device
  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    onSpeak?.call(text);
    _state = TtsState.playing;

    // 1) Edge TTS (무료, 고음질 신경망 음성)
    if (await _speakWithEdge(text)) return;

    // 2) OpenAI TTS (유료, API 키 필요)
    if (_openaiApiKey != null && await _speakWithOpenAI(text)) return;

    // 3) On-device fallback (오프라인)
    await _speakWithDevice(text);
  }

  Future<bool> _speakWithEdge(String text) async {
    try {
      _state = TtsState.loading;
      final filePath = await _edgeTts.synthesizeToFile(text);
      if (filePath == null) return false;

      _state = TtsState.playing;
      await _audioPlayer.play(DeviceFileSource(filePath));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _speakWithOpenAI(String text) async {
    try {
      _state = TtsState.loading;

      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/audio/speech'),
        headers: {
          'Authorization': 'Bearer $_openaiApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'tts-1-hd',
          'input': text,
          'voice': _openaiVoice,
          'response_format': 'mp3',
          'speed': _openaiSpeed,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return false;

      final dir = await getTemporaryDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File(
          '${dir.path}/tts_${DateTime.now().millisecondsSinceEpoch}.mp3');
      await file.writeAsBytes(response.bodyBytes);

      _state = TtsState.playing;
      await _audioPlayer.play(DeviceFileSource(file.path));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _speakWithDevice(String text) async {
    _state = TtsState.playing;
    await _flutterTts.speak(text);
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    await _audioPlayer.stop();
    _state = TtsState.idle;
  }

  Future<void> dispose() async {
    await stop();
    _audioPlayer.dispose();
  }
}
