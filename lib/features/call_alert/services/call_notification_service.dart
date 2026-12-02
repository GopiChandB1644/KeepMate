import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../core/localization/app_strings.dart';
import '../../../core/notifications/notification_service.dart';
import '../../medicine_care/services/native_alarm_bridge.dart';
import '../domain/entities/call_reminder_entity.dart';

class CallNotificationService {
  final NotificationService _notificationService;
  final NativeAlarmBridge _nativeAlarmBridge;

  static const String channelId = 'call_reminders';
  static const int _boundedHorizonDays = 30;

  CallNotificationService({
    NotificationService? notificationService,
    NativeAlarmBridge? nativeAlarmBridge,
  })  : _notificationService = notificationService ?? NotificationService(),
        _nativeAlarmBridge = nativeAlarmBridge ?? NativeAlarmBridge();

  int generateCallId(String callId) {
    final combined = 'call_alert::$callId';
    var hash = 0;
    for (var i = 0; i < combined.length; i++) {
      hash = (31 * hash + combined.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  int _generateBoundedDayId(String callId, int dayOffset) {
    if (dayOffset == 0) return generateCallId(callId);
    final combined = 'call_alert::$callId-day-$dayOffset';
    var hash = 0;
    for (var i = 0; i < combined.length; i++) {
      hash = (31 * hash + combined.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash == 0 ? dayOffset + 1 : hash;
  }

  NotificationDetails _callNotificationDetails() {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      AppStrings.callChannelName.trSafe(),
      channelDescription: AppStrings.callChannelDescription.trSafe(),
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      enableLights: true,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'action_call_now',
          AppStrings.notifActionCallNow.trSafe(),
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: darwinDetails);
  }

  Future<bool> openDialpad(String phoneNumber) {
    return _nativeAlarmBridge.openDialpad(phoneNumber);
  }

  Future<void> cancelCallReminder(String callId) async {
    await _notificationService.cancel(generateCallId(callId));
    for (var d = 1; d < _boundedHorizonDays; d++) {
      await _notificationService.cancel(_generateBoundedDayId(callId, d));
    }
    await _nativeAlarmBridge.stopActiveAlarm(medicineId: callId);
    await _nativeAlarmBridge.cancelMedicineAlarms(callId);
  }

  Future<void> scheduleCallReminder(CallReminderEntity call) async {
    await cancelCallReminder(call.id);

    if (!call.isActive || call.isCompleted || call.deletedAt != null) {
      return;
    }

    final nextTrigger = call.nextTriggerDateTime();
    if (nextTrigger == null) return;

    if (call.reminderMode == ReminderMode.alarm) {
      await _nativeAlarmBridge.scheduleAlarm(
        id: generateCallId(call.id),
        medicineId: call.id,
        medicineName: call.contactName,
        dosage: '',
        mealInstruction: call.notes?.trim() ?? '',
        doseTime: call.callTime,
        triggerDateTime: nextTrigger,
        snoozeMinutes: call.snoozeDurationMinutes,
        maxDurationMinutes: call.maximumRingingDurationMinutes,
        vibrationEnabled: call.vibrationEnabled,
        startDate: call.isOneTime ? call.scheduledDate : null,
        endDate: call.isOneTime ? call.scheduledDate : null,
        daysOfWeek: call.daysOfWeek.join(','),
        isOneShot: false,
        alarmKind: 'call',
        phoneNumber: call.phoneNumber,
      );
      return;
    }

    final title = AppStrings.callNotifTitle.trSafe({'name': call.contactName});
    final note = call.notes?.trim() ?? '';
    final body = note.isNotEmpty
        ? AppStrings.callNotifBody.trSafe({
            'phone': call.phoneNumber,
            'note': note,
          })
        : AppStrings.callNotifBodyNoNote.trSafe({'phone': call.phoneNumber});
    final payload = jsonEncode({
      'type': 'call_reminder',
      'callId': call.id,
      'phoneNumber': call.phoneNumber,
    });
    final details = _callNotificationDetails();

    if (call.isOneTime) {
      final scheduledTz = tz.TZDateTime.from(nextTrigger, tz.local);
      await _notificationService.scheduleZonedNotification(
        id: generateCallId(call.id),
        title: title,
        body: body,
        scheduledDate: scheduledTz,
        notificationDetails: details,
        payload: payload,
      );
      return;
    }

    final now = DateTime.now();
    final parts = call.callTime.split(':');
    final hour = parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9;
    final minute = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;

    for (var dayOffset = 0; dayOffset < _boundedHorizonDays; dayOffset++) {
      final candidate = DateTime(
        now.year,
        now.month,
        now.day + dayOffset,
        hour,
        minute,
      );
      if (!candidate.isAfter(now)) continue;
      if (call.daysOfWeek.isNotEmpty &&
          !call.daysOfWeek.contains(candidate.weekday)) {
        continue;
      }

      final scheduledTz = tz.TZDateTime.from(candidate, tz.local);
      await _notificationService.scheduleZonedNotification(
        id: _generateBoundedDayId(call.id, dayOffset),
        title: title,
        body: body,
        scheduledDate: scheduledTz,
        notificationDetails: details,
        payload: payload,
      );
    }
  }

  Future<void> reconcileCallReminders(List<CallReminderEntity> calls) async {
    final activeIds = calls
        .where((c) => c.isActive && !c.isCompleted && c.deletedAt == null)
        .map((c) => c.id)
        .toSet();

    // Purge any orphaned/inactive local notifications belonging to call_reminder payloads
    final pendingNotifs = await _notificationService.getPendingNotifications();
    for (final req in pendingNotifs) {
      final raw = req.payload;
      if (raw == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> &&
            decoded['type'] == 'call_reminder') {
          final callId = decoded['callId'] as String?;
          if (callId == null || !activeIds.contains(callId)) {
            await _notificationService.cancel(req.id);
          }
        }
      } catch (_) {}
    }

    // Purge any orphaned native call alarms
    final pendingNative = await _nativeAlarmBridge.getPendingNativeAlarms();
    for (final rawJson in pendingNative) {
      try {
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        if (decoded['alarmKind'] == 'call') {
          final callId = decoded['medicineId'] as String?;
          if (callId == null || !activeIds.contains(callId)) {
            await _nativeAlarmBridge.stopActiveAlarm(medicineId: callId);
            if (callId != null) {
              await _nativeAlarmBridge.cancelMedicineAlarms(callId);
            } else if (decoded['id'] is int) {
              await _nativeAlarmBridge.cancelAlarm(decoded['id'] as int);
            }
          }
        }
      } catch (_) {}
    }

    for (final call in calls) {
      await scheduleCallReminder(call);
    }
  }
}
