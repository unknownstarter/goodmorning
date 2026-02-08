import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Microsoft Edge TTS - 무료 신경망 음성 합성 (WebSocket)
/// edge-tts Python 라이브러리 프로토콜 100% 호환 구현
/// 지원 한국어 음성: SunHiNeural(여), InJoonNeural(남), HyunsuMultilingualNeural(남)
class EdgeTtsService {
  static final EdgeTtsService _instance = EdgeTtsService._();
  factory EdgeTtsService() => _instance;
  EdgeTtsService._();

  // --- 상수 (edge-tts constants.py v7.2.7 기준) ---
  static const _baseUrl =
      'speech.platform.bing.com/consumer/speech/synthesize/readaloud';
  static const _trustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const _chromiumMajorVersion = '143';
  static const _secMsGecVersion = '1-143.0.3650.75';
  static const _winEpoch = 11644473600;

  String _voice = 'ko-KR-SunHiNeural';
  String _rate = '+0%';
  String _pitch = '+0Hz';
  String _volume = '+0%';

  void configure({
    required String voice,
    String rate = '+0%',
    String pitch = '+0Hz',
    String volume = '+0%',
  }) {
    _voice = voice;
    _rate = rate;
    _pitch = pitch;
    _volume = volume;
  }

  // --- DRM 토큰 생성 (edge-tts drm.py 기준) ---

  String _generateSecMsGec() {
    double ticks =
        DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0;
    ticks += _winEpoch;
    ticks = (ticks - (ticks % 300));
    ticks *= 1e7;
    final strToHash = '${ticks.toStringAsFixed(0)}$_trustedClientToken';
    return sha256.convert(utf8.encode(strToHash)).toString().toUpperCase();
  }

  String _generateMuid() {
    final rng = Random.secure();
    return List.generate(32, (_) => rng.nextInt(16).toRadixString(16))
        .join()
        .toUpperCase();
  }

  String _generateConnectionId() {
    final rng = Random.secure();
    return List.generate(32, (_) => rng.nextInt(16).toRadixString(16)).join();
  }

  String _generateRequestId() {
    final rng = Random();
    return List.generate(32, (_) => rng.nextInt(16).toRadixString(16)).join();
  }

  String _dateToString() {
    final now = DateTime.now().toUtc();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final wd = weekdays[now.weekday - 1];
    final mo = months[now.month - 1];
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    return '$wd $mo $d ${now.year} $h:$m:$s GMT+0000 (Coordinated Universal Time)';
  }

  String _escapeXml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  // --- Pre-warm 캐시 ---
  WebSocket? _cachedWs;
  bool _isPrewarming = false;

  /// WebSocket 미리 연결 (벨소리 울릴 때 호출)
  Future<void> prewarm() async {
    if (_isPrewarming || _cachedWs != null) return;
    _isPrewarming = true;
    try {
      _cachedWs = await _connectWebSocket();
      if (_cachedWs != null) {
        print('[EdgeTTS] Pre-warm 완료');
      }
    } catch (e) {
      _cachedWs = null;
    } finally {
      _isPrewarming = false;
    }
  }

  /// 수동 HTTP → WebSocket 업그레이드 (dart:io WebSocket.connect는 403 반환)
  Future<WebSocket?> _connectWebSocket() async {
    final connectionId = _generateConnectionId();
    final secMsGec = _generateSecMsGec();
    final muid = _generateMuid();

    final url = Uri.parse(
      'https://$_baseUrl/edge/v1'
      '?TrustedClientToken=$_trustedClientToken'
      '&ConnectionId=$connectionId'
      '&Sec-MS-GEC=$secMsGec'
      '&Sec-MS-GEC-Version=$_secMsGecVersion',
    );

    final httpClient = HttpClient();
    httpClient.autoUncompress = false;
    final request = await httpClient.openUrl('GET', url);

    // WebSocket 업그레이드 헤더
    final wsKey = base64.encode(
      List.generate(16, (_) => Random().nextInt(256)),
    );
    request.headers.set('Connection', 'Upgrade');
    request.headers.set('Upgrade', 'websocket');
    request.headers.set('Sec-WebSocket-Version', '13');
    request.headers.set('Sec-WebSocket-Key', wsKey);

    // edge-tts 호환 헤더
    request.headers.set('Pragma', 'no-cache');
    request.headers.set('Cache-Control', 'no-cache');
    request.headers.set('Origin',
        'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold');
    request.headers.set('User-Agent',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        ' (KHTML, like Gecko) Chrome/$_chromiumMajorVersion.0.0.0'
        ' Safari/537.36 Edg/$_chromiumMajorVersion.0.0.0');
    request.headers.set('Accept-Language', 'en-US,en;q=0.9');
    request.headers.set('Cookie', 'muid=$muid;');

    final response = await request.close();
    if (response.statusCode != 101) {
      print('[EdgeTTS] HTTP ${response.statusCode} - 업그레이드 실패');
      return null;
    }

    final socket = await response.detachSocket();
    return WebSocket.fromUpgradedSocket(socket, serverSide: false);
  }

  /// 텍스트 → MP3 바이트 합성
  Future<Uint8List?> synthesize(String text) async {
    if (text.trim().isEmpty) return null;

    WebSocket? ws;
    try {
      final requestId = _generateRequestId();

      // 캐시된 WS가 있으면 닫고 새로 연결 (stale 방지)
      if (_cachedWs != null) {
        try { _cachedWs!.close(); } catch (_) {}
        _cachedWs = null;
      }
      ws = await _connectWebSocket();
      if (ws == null) return null;

      // 1) speech.config — 24kHz 96kbps
      ws.add(
        'X-Timestamp:${_dateToString()}\r\n'
        'Content-Type:application/json; charset=utf-8\r\n'
        'Path:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":'
        '{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"true"},'
        '"outputFormat":"audio-24khz-96kbitrate-mono-mp3"}}}}',
      );

      // 2) SSML
      final escaped = _escapeXml(text);
      final ssml =
          '<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
          'xml:lang="ko-KR">'
          '<voice name="$_voice">'
          '<prosody rate="$_rate" pitch="$_pitch" volume="$_volume">'
          '$escaped'
          '</prosody>'
          '</voice>'
          '</speak>';

      ws.add(
        'X-RequestId:$requestId\r\n'
        'Content-Type:application/ssml+xml\r\n'
        'X-Timestamp:${_dateToString()}\r\n'
        'Path:ssml\r\n\r\n'
        '$ssml',
      );

      // 3) 오디오 바이트 수집
      final audioBytes = BytesBuilder();
      final completer = Completer<Uint8List?>();

      ws.listen(
        (data) {
          if (data is String) {
            if (data.contains('Path:turn.end')) {
              if (!completer.isCompleted) {
                final result = audioBytes.takeBytes();
                completer.complete(result.isEmpty ? null : result);
              }
              ws?.close();
            }
          } else if (data is List<int>) {
            final bytes = Uint8List.fromList(data);
            if (_containsBytes(bytes, 'Path:turn.end')) {
              if (!completer.isCompleted) {
                final result = audioBytes.takeBytes();
                completer.complete(result.isEmpty ? null : result);
              }
              ws?.close();
              return;
            }
            if (_containsBytes(bytes, 'Path:audio') && bytes.length > 2) {
              final headerLen = (bytes[0] << 8) | bytes[1];
              final audioStart = headerLen + 2;
              if (bytes.length > audioStart) {
                audioBytes.add(bytes.sublist(audioStart));
              }
            }
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            final result = audioBytes.takeBytes();
            completer.complete(result.isEmpty ? null : result);
          }
        },
        onError: (e) {
          print('[EdgeTTS] WebSocket error: $e');
          if (!completer.isCompleted) completer.complete(null);
        },
      );

      return await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          print('[EdgeTTS] Timeout');
          ws?.close();
          return null;
        },
      );
    } catch (e) {
      print('[EdgeTTS] Error: $e');
      ws?.close();
      return null;
    }
  }

  bool _containsBytes(Uint8List data, String search) {
    final searchBytes = search.codeUnits;
    if (data.length < searchBytes.length) return false;
    for (int i = 0; i <= data.length - searchBytes.length; i++) {
      bool found = true;
      for (int j = 0; j < searchBytes.length; j++) {
        if (data[i + j] != searchBytes[j]) {
          found = false;
          break;
        }
      }
      if (found) return true;
    }
    return false;
  }

  /// 텍스트 → 임시 MP3 파일, 경로 반환
  Future<String?> synthesizeToFile(String text) async {
    final bytes = await synthesize(text);
    if (bytes == null || bytes.isEmpty) {
      print('[EdgeTTS] 합성 실패: voice=$_voice');
      return null;
    }

    print('[EdgeTTS] 합성 성공: ${bytes.length} bytes, voice=$_voice');
    final dir = await getTemporaryDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File(
      '${dir.path}/edge_tts_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );
    await file.writeAsBytes(bytes);
    return file.path;
  }
}
