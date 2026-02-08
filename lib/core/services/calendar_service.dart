import 'package:device_calendar/device_calendar.dart';

class CalendarEvent {
  final String title;
  final DateTime start;
  final DateTime end;
  final String? location;
  final bool isAllDay;

  const CalendarEvent({
    required this.title,
    required this.start,
    required this.end,
    this.location,
    this.isAllDay = false,
  });

  String get timeString {
    if (isAllDay) return '종일';
    final h = start.hour.toString().padLeft(2, '0');
    final m = start.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get summary {
    if (isAllDay) return '종일: $title';
    return '$timeString $title';
  }
}

class CalendarService {
  static final CalendarService _instance = CalendarService._();
  factory CalendarService() => _instance;
  CalendarService._();

  final DeviceCalendarPlugin _plugin = DeviceCalendarPlugin();

  /// 캘린더 권한 요청
  Future<bool> requestPermission() async {
    var result = await _plugin.hasPermissions();
    if (result.isSuccess && result.data == true) return true;

    result = await _plugin.requestPermissions();
    return result.isSuccess && result.data == true;
  }

  /// 오늘의 일정 가져오기
  Future<List<CalendarEvent>> getTodayEvents() async {
    try {
      final hasPermission = await _plugin.hasPermissions();
      if (!hasPermission.isSuccess || hasPermission.data != true) {
        return [];
      }

      final calendarsResult = await _plugin.retrieveCalendars();
      if (!calendarsResult.isSuccess || calendarsResult.data == null) {
        return [];
      }

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final events = <CalendarEvent>[];

      for (final calendar in calendarsResult.data!) {
        if (calendar.id == null) continue;

        final eventsResult = await _plugin.retrieveEvents(
          calendar.id!,
          RetrieveEventsParams(
            startDate: startOfDay,
            endDate: endOfDay,
          ),
        );

        if (!eventsResult.isSuccess || eventsResult.data == null) continue;

        for (final event in eventsResult.data!) {
          if (event.title == null || event.title!.isEmpty) continue;
          if (event.start == null || event.end == null) continue;

          events.add(CalendarEvent(
            title: event.title!,
            start: event.start!.toUtc().toLocal(),
            end: event.end!.toUtc().toLocal(),
            location: event.location,
            isAllDay: event.allDay ?? false,
          ));
        }
      }

      // 시간순 정렬
      events.sort((a, b) => a.start.compareTo(b.start));

      return events;
    } catch (_) {
      return [];
    }
  }

  /// 일정 요약 문자열 생성
  String summarizeEvents(List<CalendarEvent> events) {
    if (events.isEmpty) return '오늘은 일정이 없어요.';

    final buffer = StringBuffer();
    if (events.length == 1) {
      buffer.write('오늘 일정이 1개 있어요. ');
    } else {
      buffer.write('오늘 일정이 ${events.length}개 있어요. ');
    }

    for (int i = 0; i < events.length && i < 5; i++) {
      final e = events[i];
      buffer.write('${e.timeString}에 ${e.title}');
      if (e.location != null && e.location!.isNotEmpty) {
        buffer.write(', 장소는 ${e.location}');
      }
      if (i < events.length - 1 && i < 4) {
        buffer.write('. ');
      } else {
        buffer.write('.');
      }
    }

    if (events.length > 5) {
      buffer.write(' 외 ${events.length - 5}건 더 있어요.');
    }

    return buffer.toString();
  }
}
