import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class WeatherData {
  final double temperature;
  final String conditionKr;
  final int humidity;
  final double windSpeed;
  final int rainProbability;
  final String? hourlyNote;

  const WeatherData({
    required this.temperature,
    required this.conditionKr,
    required this.humidity,
    required this.windSpeed,
    required this.rainProbability,
    this.hourlyNote,
  });

  String get briefingSummary {
    final buf = StringBuffer();
    buf.write('현재 기온은 ${temperature.round()}도이고, $conditionKr');
    if (rainProbability > 30) {
      buf.write('. 오늘 비 올 확률이 $rainProbability%이니 우산 꼭 챙기세요');
    }
    if (hourlyNote != null) {
      buf.write('. $hourlyNote');
    }
    buf.write('.');
    return buf.toString();
  }
}

class WeatherService {
  static final WeatherService _instance = WeatherService._();
  factory WeatherService() => _instance;
  WeatherService._();

  WeatherData? _cached;
  DateTime? _cacheTime;

  // 서울 기본 좌표 (위치 권한 없을 때 폴백)
  static const _defaultLat = 37.5665;
  static const _defaultLon = 126.978;

  Future<WeatherData?> getWeather() async {
    // 5분 캐시
    if (_cached != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!).inMinutes < 5) {
      return _cached;
    }

    try {
      final pos = await _getPosition();
      final lat = pos?.latitude ?? _defaultLat;
      final lon = pos?.longitude ?? _defaultLon;

      final url = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$lat&longitude=$lon'
        '&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
        '&hourly=temperature_2m,precipitation_probability'
        '&timezone=auto&forecast_days=1',
      );

      final res = await http.get(url).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return _cached;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final current = data['current'] as Map<String, dynamic>;
      final hourly = data['hourly'] as Map<String, dynamic>;

      final hourlyRain = (hourly['precipitation_probability'] as List).cast<int>();
      final hourlyTimes = (hourly['time'] as List).cast<String>();

      final now = DateTime.now();
      int maxRain = 0;
      String? hourlyNote;

      for (int i = 0; i < hourlyTimes.length && i < 24; i++) {
        final t = DateTime.parse(hourlyTimes[i]);
        if (t.isAfter(now) && hourlyRain[i] > maxRain) {
          maxRain = hourlyRain[i];
          if (hourlyRain[i] > 50 && hourlyNote == null) {
            final hour = t.hour;
            hourlyNote = '${hour > 12 ? "오후 ${hour - 12}" : "오전 $hour"}시쯤부터 비가 올 수 있어요';
          }
        }
      }

      _cached = WeatherData(
        temperature: (current['temperature_2m'] as num).toDouble(),
        conditionKr: _codeToKr(current['weather_code'] as int),
        humidity: (current['relative_humidity_2m'] as num).toInt(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        rainProbability: maxRain,
        hourlyNote: hourlyNote,
      );
      _cacheTime = DateTime.now();
      return _cached;
    } catch (_) {
      return _cached;
    }
  }

  Future<Position?> _getPosition() async {
    try {
      // 권한 체크
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }

      // 마지막 알려진 위치 먼저 시도 (빠름)
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;

      // 현재 위치 (타임아웃 포함)
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  String _codeToKr(int code) => switch (code) {
        0 => '맑아요',
        1 || 2 || 3 => '구름이 좀 있어요',
        45 || 48 => '안개가 꼈어요',
        51 || 53 || 55 => '이슬비가 내려요',
        61 || 63 || 65 => '비가 와요',
        71 || 73 || 75 => '눈이 와요',
        80 || 81 || 82 => '소나기가 와요',
        95 => '천둥번개가 쳐요',
        96 || 99 => '우박이 내려요',
        _ => '날씨를 확인하기 어려워요',
      };
}
