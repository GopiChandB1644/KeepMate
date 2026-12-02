import '../entities/call_reminder_entity.dart';

abstract class CallReminderRepository {
  Future<List<CallReminderEntity>> getAllCallReminders();
  Future<CallReminderEntity?> getCallReminderById(String id);
  Future<void> saveCallReminder(CallReminderEntity callReminder);
  Future<void> setActiveStatus(String id, bool isActive);
  Future<void> markCalled(String id, {required DateTime calledAt});
  Future<void> softDeleteCallReminder(String id);
}
