import '../domain/entities/call_reminder_entity.dart';

abstract class CallState {
  const CallState();
}

class CallInitial extends CallState {
  const CallInitial();
}

class CallLoading extends CallState {
  const CallLoading();
}

class CallLoaded extends CallState {
  final List<CallReminderEntity> calls;
  final String? toastMessage;

  const CallLoaded({
    required this.calls,
    this.toastMessage,
  });

  List<CallReminderEntity> get activeCalls =>
      calls.where((c) => c.isActive && !c.isCompleted).toList();

  List<CallReminderEntity> get dueTodayCalls {
    final now = DateTime.now();
    return calls.where((c) => c.isDueOnDate(now) && !c.isCalledToday).toList();
  }

  List<CallReminderEntity> get dailyCalls =>
      calls.where((c) => c.isDaily).toList();

  List<CallReminderEntity> get oneTimeCalls =>
      calls.where((c) => c.isOneTime).toList();
}

class CallError extends CallState {
  final String message;

  const CallError(this.message);
}
