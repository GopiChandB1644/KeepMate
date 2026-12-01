import 'package:intl/intl.dart';
import '../enums/item_enums.dart';
import '../localization/app_strings.dart';

class AppDateUtils {
  AppDateUtils._();

  static final DateFormat standardFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat displayFormat = DateFormat('dd MMM yyyy');
  static final DateFormat friendlyFormat = DateFormat('d MMM, yyyy');

  /// Parse YYYY-MM-DD string into DateTime in local time without time component
  static DateTime? parseDateOnly(String? dateString) {
    if (dateString == null || dateString.trim().isEmpty) return null;
    try {
      final parsed = DateTime.parse(dateString.trim());
      return DateTime(parsed.year, parsed.month, parsed.day);
    } catch (_) {
      return null;
    }
  }

  /// Format DateTime to YYYY-MM-DD
  static String formatDateOnly(DateTime date) {
    return standardFormat.format(date);
  }

  /// Format DateTime to readable string e.g. "15 Dec 2026"
  static String formatDisplay(DateTime? date) {
    if (date == null) return AppStrings.noDate.trSafe();
    return displayFormat.format(date);
  }

  /// Convert 24-hour time string ("14:30") to 12-hour formatted time ("2:30 PM")
  static String formatTime12Hour(String? time24) {
    final am = AppStrings.amLabel.trSafe();
    final pm = AppStrings.pmLabel.trSafe();
    if (time24 == null || time24.trim().isEmpty) return '9:00 $am';
    final parts = time24.split(':');
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final minuteStr = minute.toString().padLeft(2, '0');

    if (hour == 0) return '12:$minuteStr $am';
    if (hour < 12) return '$hour:$minuteStr $am';
    if (hour == 12) return '12:$minuteStr $pm';
    return '${hour - 12}:$minuteStr $pm';
  }

  /// Calculate days remaining relative to today (0 = today, negative = past)
  static int daysDifferenceFromToday(DateTime targetDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return target.difference(today).inDays;
  }

  /// Human-friendly relative label (e.g., "Due Today", "Expires Tomorrow", "In 5 days", "Expired 2 days ago")
  static String getRelativeTimeLabel(DateTime? date) {
    if (date == null) return AppStrings.noDueDate.trSafe();
    final diff = daysDifferenceFromToday(date);
    if (diff == 0) return AppStrings.relDueToday.trSafe();
    if (diff == 1) return AppStrings.relTomorrow.trSafe();
    if (diff > 1 && diff <= 30) {
      return AppStrings.relInDays.trSafe({'count': '$diff'});
    }
    if (diff > 30) {
      return AppStrings.relInMonths.trSafe({'count': '${(diff / 30).round()}'});
    }
    if (diff == -1) return AppStrings.relExpiredYesterday.trSafe();
    return AppStrings.relExpiredDaysAgo.trSafe({'count': '${-diff}'});
  }

  /// Derive lifecycle status dynamically based on target date and completion flags
  static ItemStatus deriveStatus({
    required DateTime? targetDate,
    bool isCompleted = false,
    bool isConsumed = false,
    bool isDiscarded = false,
    bool isArchived = false,
  }) {
    if (isArchived) return ItemStatus.archived;
    if (isConsumed) return ItemStatus.consumed;
    if (isDiscarded) return ItemStatus.discarded;
    if (isCompleted) return ItemStatus.completed;
    if (targetDate == null) return ItemStatus.active;

    final diff = daysDifferenceFromToday(targetDate);
    if (diff < 0) return ItemStatus.expired;
    if (diff == 0) return ItemStatus.dueToday;
    if (diff <= 7) return ItemStatus.upcoming;
    return ItemStatus.active;
  }
}
