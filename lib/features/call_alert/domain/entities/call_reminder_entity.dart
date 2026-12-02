import '../../../../core/localization/app_strings.dart';

enum ReminderMode {
  notification('notification'),
  alarm('alarm');

  final String code;
  const ReminderMode(this.code);

  static ReminderMode fromCode(String code) {
    return code == 'alarm' ? ReminderMode.alarm : ReminderMode.notification;
  }
}

enum CallFrequency {
  daily('daily', 'Daily Call'),
  oneTime('one_time', 'One-Time Call');

  final String code;
  final String label;
  const CallFrequency(this.code, this.label);

  String get localizedLabel => label.trSafe();

  static CallFrequency fromCode(String code) {
    return CallFrequency.values.firstWhere(
      (e) => e.code == code,
      orElse: () => CallFrequency.daily,
    );
  }
}

class CallReminderEntity {
  final String id;
  final String contactName;
  final String phoneNumber;
  final String? notes;
  final String callTime; // "HH:mm"
  final CallFrequency frequency;
  final String? scheduledDate; // "YYYY-MM-DD" for one-time calls
  final List<int> daysOfWeek;
  final ReminderMode reminderMode;
  final bool isActive;
  final bool isCompleted;
  final String? lastCalledAt;
  final int snoozeDurationMinutes;
  final int maximumRingingDurationMinutes;
  final bool vibrationEnabled;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;

  const CallReminderEntity({
    required this.id,
    required this.contactName,
    required this.phoneNumber,
    this.notes,
    required this.callTime,
    this.frequency = CallFrequency.daily,
    this.scheduledDate,
    this.daysOfWeek = const [1, 2, 3, 4, 5, 6, 7],
    this.reminderMode = ReminderMode.notification,
    this.isActive = true,
    this.isCompleted = false,
    this.lastCalledAt,
    this.snoozeDurationMinutes = 5,
    this.maximumRingingDurationMinutes = 10,
    this.vibrationEnabled = true,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get isDaily => frequency == CallFrequency.daily;
  bool get isOneTime => frequency == CallFrequency.oneTime;

  bool get isCalledToday {
    if (lastCalledAt == null || lastCalledAt!.isEmpty) return false;
    final parsed = DateTime.tryParse(lastCalledAt!)?.toLocal();
    if (parsed == null) return false;
    final now = DateTime.now();
    return parsed.year == now.year &&
        parsed.month == now.month &&
        parsed.day == now.day;
  }

  bool isDueOnDate(DateTime date) {
    if (!isActive || isCompleted || deletedAt != null) return false;
    if (isOneTime) {
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      return scheduledDate == dateStr;
    }
    return daysOfWeek.contains(date.weekday);
  }

  /// Next upcoming trigger [DateTime] if still scheduled in the future, else `null`.
  DateTime? nextTriggerDateTime([DateTime? from]) {
    if (!isActive || isCompleted || deletedAt != null) return null;
    final parts = callTime.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    final now = from ?? DateTime.now();

    if (isOneTime) {
      if (scheduledDate == null || scheduledDate!.isEmpty) return null;
      final parsedDate = DateTime.tryParse(scheduledDate!);
      if (parsedDate == null) return null;
      final target = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        hour,
        minute,
      );
      return target.isAfter(now) ? target : null;
    }

    var candidate = DateTime(now.year, now.month, now.day, hour, minute);
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    for (var i = 0; i < 8; i++) {
      if (daysOfWeek.isEmpty || daysOfWeek.contains(candidate.weekday)) {
        return candidate;
      }
      candidate = candidate.add(const Duration(days: 1));
    }
    return null;
  }

  CallReminderEntity copyWith({
    String? id,
    String? contactName,
    String? phoneNumber,
    String? notes,
    bool clearNotes = false,
    String? callTime,
    CallFrequency? frequency,
    String? scheduledDate,
    bool clearScheduledDate = false,
    List<int>? daysOfWeek,
    ReminderMode? reminderMode,
    bool? isActive,
    bool? isCompleted,
    String? lastCalledAt,
    int? snoozeDurationMinutes,
    int? maximumRingingDurationMinutes,
    bool? vibrationEnabled,
    String? createdAt,
    String? updatedAt,
    String? deletedAt,
  }) {
    return CallReminderEntity(
      id: id ?? this.id,
      contactName: contactName ?? this.contactName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      notes: clearNotes ? null : (notes ?? this.notes),
      callTime: callTime ?? this.callTime,
      frequency: frequency ?? this.frequency,
      scheduledDate:
          clearScheduledDate ? null : (scheduledDate ?? this.scheduledDate),
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      reminderMode: reminderMode ?? this.reminderMode,
      isActive: isActive ?? this.isActive,
      isCompleted: isCompleted ?? this.isCompleted,
      lastCalledAt: lastCalledAt ?? this.lastCalledAt,
      snoozeDurationMinutes:
          snoozeDurationMinutes ?? this.snoozeDurationMinutes,
      maximumRingingDurationMinutes:
          maximumRingingDurationMinutes ?? this.maximumRingingDurationMinutes,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }
}
