import 'package:drift/drift.dart';

/// Stores scheduled mobile call reminders (`one_time` or `daily`).
class CallReminders extends Table {
  TextColumn get id => text()();
  TextColumn get contactName => text()();
  TextColumn get phoneNumber => text()();
  TextColumn get notes => text().nullable()();

  /// Wall-clock time in 24h `HH:mm` format.
  TextColumn get callTime => text()();

  /// `'daily'` or `'one_time'`.
  TextColumn get scheduleType =>
      text().withDefault(const Constant('daily'))();

  /// Required when [scheduleType] == `'one_time'` (`YYYY-MM-DD`).
  TextColumn get scheduledDate => text().nullable()();

  /// Comma-separated ISO weekdays (`1` = Monday .. `7` = Sunday).
  TextColumn get daysOfWeek =>
      text().withDefault(const Constant('1,2,3,4,5,6,7'))();

  /// `'notification'` or `'alarm'`.
  TextColumn get reminderMode =>
      text().withDefault(const Constant('notification'))();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  BoolColumn get isCompleted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get lastCalledAt => text().nullable()();

  IntColumn get snoozeDurationMinutes =>
      integer().withDefault(const Constant(5))();
  IntColumn get maximumRingingDurationMinutes =>
      integer().withDefault(const Constant(10))();
  BoolColumn get vibrationEnabled =>
      boolean().withDefault(const Constant(true))();

  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get deletedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
