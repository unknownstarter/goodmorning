import 'package:speech_to_text/speech_to_text.dart';

class SttService {
  static final SttService _instance = SttService._();
  factory SttService() => _instance;
  SttService._();

  final SpeechToText _stt = SpeechToText();
  bool _isInitialized = false;
  bool get isAvailable => _isInitialized;

  void Function(String text, bool isFinal)? onResult;
  void Function()? onListeningDone;

  Future<bool> initialize() async {
    _isInitialized = await _stt.initialize(
      onError: (error) {
        _isInitialized = false;
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          onListeningDone?.call();
        }
      },
    );
    return _isInitialized;
  }

  Future<void> startListening() async {
    if (!_isInitialized) return;

    await _stt.listen(
      localeId: 'ko_KR',
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      onResult: (result) {
        onResult?.call(
          result.recognizedWords,
          result.finalResult,
        );
      },
    );
  }

  Future<void> stopListening() async {
    await _stt.stop();
  }

  Future<void> cancelListening() async {
    await _stt.cancel();
  }
}
