import 'package:flutter/services.dart';

class ReminderItem {
  final String title;
  final DateTime? dueDate;
  final bool isCompleted;
  final int priority; // 0=none, 1=low, 5=medium, 9=high

  const ReminderItem({
    required this.title,
    this.dueDate,
    this.isCompleted = false,
    this.priority = 0,
  });

  String get priorityLabel => switch (priority) {
        9 => '높음',
        5 => '보통',
        1 => '낮음',
        _ => '',
      };

  String get summary {
    final buf = StringBuffer(title);
    if (dueDate != null) {
      final h = dueDate!.hour.toString().padLeft(2, '0');
      final m = dueDate!.minute.toString().padLeft(2, '0');
      buf.write(' ($h:$m)');
    }
    return buf.toString();
  }
}

class ReminderService {
  static final ReminderService _instance = ReminderService._();
  factory ReminderService() => _instance;
  ReminderService._();

  static const _channel = MethodChannel('com.goodmorning/reminders');

  /// 오늘의 미완료 리마인더 가져오기
  Future<List<ReminderItem>> getTodayReminders() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getTodayReminders');
      if (result == null) return [];

      return result.map((item) {
        final map = Map<String, dynamic>.from(item as Map);
        return ReminderItem(
          title: map['title'] as String? ?? '',
          dueDate: map['dueDate'] != null
              ? DateTime.fromMillisecondsSinceEpoch(map['dueDate'] as int)
              : null,
          isCompleted: map['isCompleted'] as bool? ?? false,
          priority: map['priority'] as int? ?? 0,
        );
      }).where((r) => r.title.isNotEmpty && !r.isCompleted).toList();
    } on PlatformException {
      return [];
    } catch (_) {
      return [];
    }
  }
}
