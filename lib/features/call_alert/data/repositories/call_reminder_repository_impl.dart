import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/call_reminder_entity.dart';
import '../../domain/repositories/call_reminder_repository.dart';

class CallReminderRepositoryImpl implements CallReminderRepository {
  final AppDatabase _db;

  CallReminderRepositoryImpl({required AppDatabase db}) : _db = db;

  CallReminderEntity _mapRow(CallReminder row) {
    final days = row.daysOfWeek
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toList();

    return CallReminderEntity(
      id: row.id,
      contactName: row.contactName,
      phoneNumber: row.phoneNumber,
      notes: row.notes,
      callTime: row.callTime,
      frequency: CallFrequency.fromCode(row.scheduleType),
      scheduledDate: row.scheduledDate,
      daysOfWeek: days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days,
      reminderMode: ReminderMode.fromCode(row.reminderMode),
      isActive: row.isActive,
      isCompleted: row.isCompleted,
      lastCalledAt: row.lastCalledAt,
      snoozeDurationMinutes: row.snoozeDurationMinutes,
      maximumRingingDurationMinutes: row.maximumRingingDurationMinutes,
      vibrationEnabled: row.vibrationEnabled,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
    );
  }

  @override
  Future<List<CallReminderEntity>> getAllCallReminders() async {
    final rows = await (_db.select(_db.callReminders)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.callTime)]))
        .get();
    return rows.map(_mapRow).toList();
  }

  @override
  Future<CallReminderEntity?> getCallReminderById(String id) async {
    final row = await (_db.select(_db.callReminders)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<void> saveCallReminder(CallReminderEntity call) async {
    await _db.into(_db.callReminders).insertOnConflictUpdate(
          CallRemindersCompanion.insert(
            id: call.id,
            contactName: call.contactName,
            phoneNumber: call.phoneNumber,
            notes: Value(call.notes),
            callTime: call.callTime,
            scheduleType: Value(call.frequency.code),
            scheduledDate: Value(call.scheduledDate),
            daysOfWeek: Value(call.daysOfWeek.join(',')),
            reminderMode: Value(call.reminderMode.code),
            isActive: Value(call.isActive),
            isCompleted: Value(call.isCompleted),
            lastCalledAt: Value(call.lastCalledAt),
            snoozeDurationMinutes: Value(call.snoozeDurationMinutes),
            maximumRingingDurationMinutes:
                Value(call.maximumRingingDurationMinutes),
            vibrationEnabled: Value(call.vibrationEnabled),
            createdAt: call.createdAt,
            updatedAt: call.updatedAt,
            deletedAt: Value(call.deletedAt),
          ),
        );
  }

  @override
  Future<void> setActiveStatus(String id, bool isActive) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await (_db.update(_db.callReminders)..where((t) => t.id.equals(id))).write(
      CallRemindersCompanion(
        isActive: Value(isActive),
        updatedAt: Value(nowIso),
      ),
    );
  }

  @override
  Future<void> markCalled(String id, {required DateTime calledAt}) async {
    final existing = await getCallReminderById(id);
    if (existing == null) return;
    final nowIso = calledAt.toUtc().toIso8601String();
    await (_db.update(_db.callReminders)..where((t) => t.id.equals(id))).write(
      CallRemindersCompanion(
        lastCalledAt: Value(nowIso),
        isCompleted: Value(existing.isOneTime),
        isActive: Value(existing.isOneTime ? false : existing.isActive),
        updatedAt: Value(nowIso),
      ),
    );
  }

  @override
  Future<void> softDeleteCallReminder(String id) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await (_db.update(_db.callReminders)..where((t) => t.id.equals(id))).write(
      CallRemindersCompanion(
        isActive: const Value(false),
        deletedAt: Value(nowIso),
        updatedAt: Value(nowIso),
      ),
    );
  }
}
