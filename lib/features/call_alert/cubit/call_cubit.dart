import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/entities/call_reminder_entity.dart';
import '../domain/repositories/call_reminder_repository.dart';
import '../services/call_notification_service.dart';
import 'call_state.dart';

class CallCubit extends Cubit<CallState> {
  final CallReminderRepository _repository;
  final CallNotificationService _notificationService;

  CallCubit({
    required CallReminderRepository repository,
    required CallNotificationService notificationService,
  })  : _repository = repository,
        _notificationService = notificationService,
        super(const CallInitial());

  Future<void> loadCalls({String? toastMessage}) async {
    emit(const CallLoading());
    try {
      final calls = await _repository.getAllCallReminders();
      emit(CallLoaded(calls: calls, toastMessage: toastMessage));
    } catch (e) {
      emit(CallError(e.toString()));
    }
  }

  Future<void> saveCallReminder(CallReminderEntity call) async {
    try {
      await _repository.saveCallReminder(call);
      await _notificationService.scheduleCallReminder(call);
      await loadCalls();
    } catch (e) {
      emit(CallError(e.toString()));
    }
  }

  Future<void> toggleActiveStatus(String id, bool isActive) async {
    try {
      await _repository.setActiveStatus(id, isActive);
      final updated = await _repository.getCallReminderById(id);
      if (updated != null) {
        if (updated.isActive && !updated.isCompleted) {
          await _notificationService.scheduleCallReminder(updated);
        } else {
          await _notificationService.cancelCallReminder(id);
        }
      } else {
        await _notificationService.cancelCallReminder(id);
      }
      await loadCalls();
    } catch (e) {
      emit(CallError(e.toString()));
    }
  }

  Future<void> markCalled(String id) async {
    try {
      await _repository.markCalled(id, calledAt: DateTime.now());
      final updated = await _repository.getCallReminderById(id);
      if (updated == null || updated.isCompleted || !updated.isActive) {
        await _notificationService.cancelCallReminder(id);
      }
      await loadCalls();
    } catch (e) {
      emit(CallError(e.toString()));
    }
  }

  Future<void> deleteCallReminder(String id) async {
    try {
      await _notificationService.cancelCallReminder(id);
      await _repository.softDeleteCallReminder(id);
      await loadCalls();
    } catch (e) {
      emit(CallError(e.toString()));
    }
  }

  Future<bool> openDialpadForCall(CallReminderEntity call) async {
    final opened = await _notificationService.openDialpad(call.phoneNumber);
    if (opened && call.isActive && !call.isCompleted) {
      // One-time call stays active until user marks called or can keep status clear;
      // stop any active alarm if ringing for this contact.
      if (call.reminderMode == ReminderMode.alarm) {
        await _notificationService.cancelCallReminder(call.id);
        if (call.isDaily) {
          await _notificationService.scheduleCallReminder(call);
        }
      }
    }
    return opened;
  }

  Future<void> reconcileAll() async {
    final calls = await _repository.getAllCallReminders();
    await _notificationService.reconcileCallReminders(calls);
    await loadCalls();
  }
}
