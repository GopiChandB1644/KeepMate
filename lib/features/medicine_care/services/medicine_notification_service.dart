import 'dart:convert';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../../../core/localization/app_strings.dart';
import '../../../../core/notifications/notification_service.dart';
import '../domain/entities/medicine_entity.dart';
import 'native_alarm_bridge.dart';

class MedicineNotificationService {
  final NotificationService _notificationService;
  final NativeAlarmBridge _nativeAlarmBridge;

  static const String channelId = 'medicine_reminders';
  static const String channelName = 'Medicine Reminders';
  static const String channelDescription =
      'Timely notifications for scheduled medication doses';

  static const String caregiverChannelId = 'caregiver_alerts';
  static const String caregiverChannelName = 'Caregiver Dose Alerts';
  static const String caregiverChannelDescription =
      'Unconfirmed medicine alerts sent after grace period';

  MedicineNotificationService({
    NotificationService? notificationService,
    NativeAlarmBridge? nativeAlarmBridge,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _notificationService = notificationService ?? NotificationService(),
        _nativeAlarmBridge = nativeAlarmBridge ?? NativeAlarmBridge();

  NotificationDetails _medicineNotificationDetails({
    required String medicineName,
    required String dosage,
    required String mealInstruction,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      AppStrings.medicineChannelName.trSafe(),
      channelDescription: AppStrings.medicineChannelDescription.trSafe(),
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      enableLights: true,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'action_taken',
          AppStrings.takenTick.trSafe(),
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'action_snooze',
          AppStrings.notifActionSnooze15m.trSafe(),
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          'action_skip',
          AppStrings.notifActionSkip.trSafe(),
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: 'MEDICINE_ACTIONS',
    );

    return NotificationDetails(android: androidDetails, iOS: darwinDetails);
  }

  static const int _boundedHorizonDays = 30;

  int generateNotificationId(String medicineId, String doseTime) {
    // Generate deterministic 31-bit positive int from medicineId + doseTime
    final combined = '$medicineId-$doseTime';
    var hash = 0;
    for (var i = 0; i < combined.length; i++) {
      hash = (31 * hash + combined.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  int _generateBoundedDayNotificationId(
      String medicineId, String doseTime, int dayOffset) {
    if (dayOffset == 0) return generateNotificationId(medicineId, doseTime);
    final combined = '$medicineId-$doseTime-day-$dayOffset';
    var hash = 0;
    for (var i = 0; i < combined.length; i++) {
      hash = (31 * hash + combined.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash == 0 ? dayOffset + 1 : hash;
  }

  Future<void> _cancelNotificationInstancesForSchedule(
      String medicineId, String doseTime) async {
    final baseId = generateNotificationId(medicineId, doseTime);
    await _notificationService.cancel(baseId);
    for (var d = 1; d < _boundedHorizonDays; d++) {
      await _notificationService
          .cancel(_generateBoundedDayNotificationId(medicineId, doseTime, d));
    }
  }

  tz.TZDateTime? _computeNextValidTriggerDate(
    MedicineEntity medicine,
    MedicineScheduleEntity schedule,
    tz.TZDateTime now,
  ) {
    final parts = schedule.doseTime.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts[1]) ?? 0;

    final parsedStart = DateTime.tryParse(medicine.startDate);
    final parsedEnd =
        medicine.endDate != null ? DateTime.tryParse(medicine.endDate!) : null;
    final endOfDay = parsedEnd != null
        ? tz.TZDateTime(
            tz.local,
            parsedEnd.year,
            parsedEnd.month,
            parsedEnd.day,
            23,
            59,
            59,
          )
        : null;

    var candidate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (candidate.isBefore(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }

    if (parsedStart != null) {
      final startCandidate = tz.TZDateTime(
        tz.local,
        parsedStart.year,
        parsedStart.month,
        parsedStart.day,
        hour,
        minute,
      );
      if (candidate.isBefore(startCandidate)) {
        candidate = startCandidate.isBefore(now)
            ? startCandidate.add(const Duration(days: 1))
            : startCandidate;
      }
    }

    final allowedDays = schedule.daysOfWeek.isEmpty
        ? const [1, 2, 3, 4, 5, 6, 7]
        : schedule.daysOfWeek;

    for (var i = 0; i < 366; i++) {
      if (endOfDay != null && candidate.isAfter(endOfDay)) {
        return null;
      }
      if (allowedDays.contains(candidate.weekday)) {
        return candidate;
      }
      candidate = candidate.add(const Duration(days: 1));
    }
    return null;
  }

  Future<List<int>> scheduleMedicineSchedules(MedicineEntity medicine) async {
    if (!medicine.isActive || medicine.medicine.deletedAt != null) {
      await cancelMedicineSchedules(medicine.id, medicine.schedules);
      return [];
    }

    final scheduledIds = <int>[];
    final now = tz.TZDateTime.now(tz.local);

    for (final schedule in medicine.schedules) {
      final notifId = generateNotificationId(medicine.id, schedule.doseTime);
      if (!schedule.reminderEnabled) {
        await _cancelNotificationInstancesForSchedule(
            medicine.id, schedule.doseTime);
        await _nativeAlarmBridge.cancelAlarm(notifId);
        continue;
      }

      final scheduledDate = _computeNextValidTriggerDate(medicine, schedule, now);
      if (scheduledDate == null) {
        await _cancelNotificationInstancesForSchedule(
            medicine.id, schedule.doseTime);
        await _nativeAlarmBridge.cancelAlarm(notifId);
        continue;
      }

      if (medicine.reminderMode == MedicineReminderMode.alarm) {
        // ALARM MODE: Use native Android AlarmManager for continuous ringing & full-screen UI
        // Ensure no duplicate standard notification is scheduled
        await _nativeAlarmBridge.syncAlarmStrings();
        await _cancelNotificationInstancesForSchedule(
            medicine.id, schedule.doseTime);

        final localizedMeal = medicine.instructions.localizedLabel;
        final success = await _nativeAlarmBridge.scheduleAlarm(
          id: notifId,
          medicineId: medicine.id,
          medicineName: medicine.name,
          dosage: medicine.dosage,
          mealInstruction: localizedMeal,
          doseTime: schedule.doseTime,
          triggerDateTime: scheduledDate,
          snoozeMinutes: medicine.snoozeDurationMinutes,
          maxDurationMinutes: medicine.maximumRingingDurationMinutes,
          vibrationEnabled: medicine.vibrationEnabled,
          soundUri: medicine.alarmSound,
          startDate: medicine.startDate,
          endDate: medicine.endDate,
          daysOfWeek: schedule.schedule.daysOfWeek,
          isOneShot: false,
        );
        if (success) {
          scheduledIds.add(notifId);
        }
      } else {
        // NOTIFICATION MODE: Standard high-priority notification with existing action buttons
        // Ensure no native AlarmManager alarm is left active
        await _nativeAlarmBridge.cancelAlarm(notifId);
        await _cancelNotificationInstancesForSchedule(
            medicine.id, schedule.doseTime);

        final payload = jsonEncode({
          'type': 'medicine_dose',
          'medicineId': medicine.id,
          'medicineName': medicine.name,
          'dosage': medicine.dosage,
          'scheduledTime': schedule.doseTime,
          'scheduleId': schedule.id,
        });

        final localizedMeal = medicine.instructions.localizedLabel;
        final details = _medicineNotificationDetails(
          medicineName: medicine.name,
          dosage: medicine.dosage,
          mealInstruction: localizedMeal,
        );
        final notifTitle =
            AppStrings.medicineNotifTitle.trSafe({'name': medicine.name});
        final notifBody = AppStrings.medicineNotifBody.trSafe({
          'dosage': medicine.dosage,
          'instruction': localizedMeal,
        });

        final isUnboundedDaily =
            medicine.endDate == null && schedule.daysOfWeek.length >= 7;

        if (isUnboundedDaily) {
          final success = await _notificationService.scheduleZonedNotification(
            id: notifId,
            title: notifTitle,
            body: notifBody,
            scheduledDate: scheduledDate,
            notificationDetails: details,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: payload,
          );
          if (success) {
            scheduledIds.add(notifId);
          }
        } else {
          // Bounded by endDate or specific daysOfWeek: schedule discrete occurrences
          // so notifications automatically stop after the course ends.
          final parsedEnd = medicine.endDate != null
              ? DateTime.tryParse(medicine.endDate!)
              : null;
          final endOfDay = parsedEnd != null
              ? tz.TZDateTime(
                  tz.local,
                  parsedEnd.year,
                  parsedEnd.month,
                  parsedEnd.day,
                  23,
                  59,
                  59,
                )
              : null;
          final allowedDays = schedule.daysOfWeek.isEmpty
              ? const [1, 2, 3, 4, 5, 6, 7]
              : schedule.daysOfWeek;

          var occIndex = 0;
          var cursor = scheduledDate;
          for (var dayStep = 0;
              dayStep < _boundedHorizonDays && occIndex < _boundedHorizonDays;
              dayStep++) {
            if (endOfDay != null && cursor.isAfter(endOfDay)) break;
            if (allowedDays.contains(cursor.weekday)) {
              final occId = _generateBoundedDayNotificationId(
                  medicine.id, schedule.doseTime, occIndex);
              final success =
                  await _notificationService.scheduleZonedNotification(
                id: occId,
                title: notifTitle,
                body: notifBody,
                scheduledDate: cursor,
                notificationDetails: details,
                payload: payload,
              );
              if (success) {
                scheduledIds.add(occId);
              }
              occIndex++;
            }
            cursor = cursor.add(const Duration(days: 1));
          }
        }
      }
    }

    // Inspect pending notifications for diagnostics
    await _notificationService.getPendingNotifications();
    return scheduledIds;
  }

  Future<void> cancelMedicineSchedules(
      String medicineId, List<MedicineScheduleEntity> schedules) async {
    for (final schedule in schedules) {
      await _cancelNotificationInstancesForSchedule(
          medicineId, schedule.doseTime);
    }
    // Cancel any active snooze notifications for this medicine
    final snoozeNotifId = (medicineId.hashCode + 9999).abs() & 0x7FFFFFFF;
    await _notificationService.cancel(snoozeNotifId);

    await _nativeAlarmBridge.stopActiveAlarm(medicineId: medicineId);
    await _nativeAlarmBridge.cancelMedicineAlarms(medicineId);
  }

  /// Reconciles SQLite medicines against scheduled native alarms and local notifications.
  /// Purges any orphaned/deleted/paused/completed native alarms and refreshes active schedules.
  Future<void> reconcileMedicines(List<MedicineEntity> allMedicines) async {
    final medMap = {for (final m in allMedicines) m.id: m};

    final pendingRaw = await _nativeAlarmBridge.getPendingNativeAlarms();
    final orphanedMedIds = <String>{};
    for (final raw in pendingRaw) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final medId = decoded['medicineId'] as String?;
        final isOneShot = decoded['isOneShot'] as bool? ?? false;
        if (medId == null || medId.isEmpty || isOneShot) continue;

        final med = medMap[medId];
        if (med == null || !med.isActive || med.medicine.deletedAt != null) {
          orphanedMedIds.add(medId);
        }
      } catch (_) {}
    }

    for (final medId in orphanedMedIds) {
      await _nativeAlarmBridge.stopActiveAlarm(medicineId: medId);
      await _nativeAlarmBridge.cancelMedicineAlarms(medId);
    }

    // Purge any orphaned flutter_local_notifications (e.g. after reinstall/DB reset)
    final pendingLocal = await _notificationService.getPendingNotifications();
    for (final req in pendingLocal) {
      final payload = req.payload;
      if (payload == null || payload.isEmpty) continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map<String, dynamic>) {
          final type = decoded['type'] as String?;
          if (type == 'medicine_dose' || type == 'medicine_snooze') {
            final medId = decoded['medicineId'] as String?;
            final med = medId != null ? medMap[medId] : null;
            if (med == null ||
                !med.isActive ||
                med.medicine.deletedAt != null) {
              await _notificationService.cancel(req.id);
            }
          }
        }
      } catch (_) {}
    }

    for (final med in allMedicines) {
      if (!med.isActive || med.medicine.deletedAt != null) {
        await cancelMedicineSchedules(med.id, med.schedules);
      } else {
        await scheduleMedicineSchedules(med);
      }
    }
  }

  Future<bool> scheduleSnoozeNotification({
    required String medicineId,
    required String medicineName,
    required String dosage,
    required String mealInstruction,
    int minutes = 15,
  }) async {
    final notifId = (medicineId.hashCode + 9999).abs() & 0x7FFFFFFF;
    final scheduledDate =
        tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));

    final payload = jsonEncode({
      'type': 'medicine_snooze',
      'medicineId': medicineId,
      'medicineName': medicineName,
      'dosage': dosage,
    });

    final details = _medicineNotificationDetails(
      medicineName: medicineName,
      dosage: dosage,
      mealInstruction: mealInstruction,
    );

    final success = await _notificationService.scheduleZonedNotification(
      id: notifId,
      title: AppStrings.medicineSnoozeTitle.trSafe({'name': medicineName}),
      body: AppStrings.medicineSnoozeBody.trSafe({
        'dosage': dosage,
        'instruction': mealInstruction,
        'mins': '$minutes',
      }),
      scheduledDate: scheduledDate,
      notificationDetails: details,
      payload: payload,
    );

    await _notificationService.getPendingNotifications();
    return success;
  }
}
