import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class NewsItem {
  final String title;
  final String? source;
  final DateTime? pubDate;

  const NewsItem({
    required this.title,
    this.source,
    this.pubDate,
  });

  String get summary {
    if (source != null) return '$title ($source)';
    return title;
  }
}

class NewsService {
  static final NewsService _instance = NewsService._();
  factory NewsService() => _instance;
  NewsService._();

  static const _rssUrl =
      'https://news.google.com/rss?hl=ko&gl=KR&ceid=KR:ko';

  List<NewsItem>? _cache;
  DateTime? _cacheTime;

  /// 오늘의 주요 뉴스 헤드라인 가져오기
  Future<List<NewsItem>> getTopHeadlines({int limit = 5}) async {
    // 30분 캐시
    if (_cache != null &&
        _cacheTime != null &&
        DateTime.now().difference(_cacheTime!).inMinutes < 30) {
      return _cache!.take(limit).toList();
    }

    try {
      final response = await http
          .get(Uri.parse(_rssUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return [];

      final document = XmlDocument.parse(response.body);
      final items = document.findAllElements('item');

      final news = <NewsItem>[];
      for (final item in items) {
        final title = item.getElement('title')?.innerText ?? '';
        if (title.isEmpty) continue;

        // Google News title format: "뉴스 제목 - 출처"
        String cleanTitle = title;
        String? source;
        final dashIndex = title.lastIndexOf(' - ');
        if (dashIndex > 0) {
          cleanTitle = title.substring(0, dashIndex).trim();
          source = title.substring(dashIndex + 3).trim();
        }

        DateTime? pubDate;
        final pubDateStr = item.getElement('pubDate')?.innerText;
        if (pubDateStr != null) {
          pubDate = _parseRfc822(pubDateStr);
        }

        news.add(NewsItem(
          title: cleanTitle,
          source: source,
          pubDate: pubDate,
        ));
      }

      _cache = news;
      _cacheTime = DateTime.now();
      return news.take(limit).toList();
    } catch (_) {
      return _cache?.take(limit).toList() ?? [];
    }
  }

  /// RFC 822 날짜 파싱 (간이)
  DateTime? _parseRfc822(String dateStr) {
    try {
      return DateTime.tryParse(dateStr) ?? _parseManual(dateStr);
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseManual(String dateStr) {
    try {
      // "Thu, 06 Feb 2026 10:30:00 GMT" 형식
      final months = {
        'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4,
        'May': 5, 'Jun': 6, 'Jul': 7, 'Aug': 8,
        'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
      };
      final parts = dateStr.split(' ');
      if (parts.length < 5) return null;

      final day = int.parse(parts[1]);
      final month = months[parts[2]] ?? 1;
      final year = int.parse(parts[3]);
      final timeParts = parts[4].split(':');
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final second = timeParts.length > 2 ? int.parse(timeParts[2]) : 0;

      return DateTime.utc(year, month, day, hour, minute, second);
    } catch (_) {
      return null;
    }
  }
}
