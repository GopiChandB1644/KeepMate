import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/notifications/notification_service.dart';
import 'package:keepremind/features/call_alert/cubit/call_cubit.dart';
import 'package:keepremind/features/call_alert/cubit/call_state.dart';
import 'package:keepremind/features/call_alert/data/repositories/call_reminder_repository_impl.dart';
import 'package:keepremind/features/call_alert/domain/entities/call_reminder_entity.dart';
import 'package:keepremind/features/call_alert/services/call_notification_service.dart';
import 'package:keepremind/features/medicine_care/services/native_alarm_bridge.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class _RecordedCallZoned {
  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final String? payload;
  _RecordedCallZoned(
      this.id, this.title, this.body, this.scheduledDate, this.payload);
}

class _SpyNotificationService extends NotificationService {
  final List<_RecordedCallZoned> scheduled = [];
  final List<int> cancelled = [];
  List<PendingNotificationRequest> pending = [];

  @override
  Future<void> init() async {}

  @override
  Future<bool> scheduleZonedNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    DateTimeComponents? matchDateTimeComponents,
    String? payload,
  }) async {
    scheduled.add(
      _RecordedCallZoned(id, title, body, scheduledDate, payload),
    );
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
  }

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return pending;
  }
}

class _RecordedNativeCallAlarm {
  final int id;
  final String entityId;
  final String name;
  final String alarmKind;
  final String? phoneNumber;
  final String? startDate;
  final String? endDate;
  final bool isOneShot;
  _RecordedNativeCallAlarm({
    required this.id,
    required this.entityId,
    required this.name,
    required this.alarmKind,
    required this.phoneNumber,
    required this.startDate,
    required this.endDate,
    required this.isOneShot,
  });
}

class _SpyNativeAlarmBridge implements NativeAlarmBridge {
  final List<_RecordedNativeCallAlarm> scheduledAlarms = [];
  final List<String> cancelledEntities = [];
  final List<String> stoppedEntities = [];
  final List<String> dialedNumbers = [];
  List<String> pendingNativeJson = [];

  @override
  Future<bool> scheduleAlarm({
    required int id,
    required String medicineId,
    required String medicineName,
    required String dosage,
    required String mealInstruction,
    required String doseTime,
    required DateTime triggerDateTime,
    int snoozeMinutes = 5,
    int maxDurationMinutes = 10,
    bool vibrationEnabled = true,
    String? soundUri,
    String? startDate,
    String? endDate,
    String daysOfWeek = '1,2,3,4,5,6,7',
    bool isOneShot = false,
    String alarmKind = 'medicine',
    String? phoneNumber,
  }) async {
    scheduledAlarms.add(_RecordedNativeCallAlarm(
      id: id,
      entityId: medicineId,
      name: medicineName,
      alarmKind: alarmKind,
      phoneNumber: phoneNumber,
      startDate: startDate,
      endDate: endDate,
      isOneShot: isOneShot,
    ));
    return true;
  }

  @override
  Future<bool> cancelAlarm(int id) async => true;

  @override
  Future<bool> cancelMedicineAlarms(String medicineId) async {
    cancelledEntities.add(medicineId);
    return true;
  }

  @override
  Future<bool> cancelAllAlarms() async => true;

  @override
  Future<bool> stopActiveAlarm({String? medicineId}) async {
    if (medicineId != null) stoppedEntities.add(medicineId);
    return true;
  }

  @override
  Future<bool> canScheduleExactAlarms() async => true;

  @override
  Future<bool> canUseFullScreenIntent() async => true;

  @override
  Future<bool> openExactAlarmSettings() async => true;

  @override
  Future<List<Map<String, dynamic>>> getPendingAlarmActions() async => [];

  @override
  Future<void> removePendingAlarmAction(String actionId) async {}

  @override
  Future<void> clearPendingAlarmActions() async {}

  @override
  Future<List<String>> getPendingNativeAlarms() async => pendingNativeJson;

  @override
  Future<bool> syncAlarmStrings() async => true;

  @override
  Future<bool> openDialpad(String phoneNumber) async {
    dialedNumbers.add(phoneNumber);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('UTC'));
  });

  group('CallAlert Lifecycle & Dialpad Integration Tests', () {
    late AppDatabase db;
    late CallReminderRepositoryImpl repo;
    late _SpyNotificationService spyNotif;
    late _SpyNativeAlarmBridge spyBridge;
    late CallNotificationService callNotifService;
    late CallCubit cubit;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = CallReminderRepositoryImpl(db: db);
      spyNotif = _SpyNotificationService();
      spyBridge = _SpyNativeAlarmBridge();
      callNotifService = CallNotificationService(
        notificationService: spyNotif,
        nativeAlarmBridge: spyBridge,
      );
      cubit = CallCubit(
        repository: repo,
        notificationService: callNotifService,
      );
    });

    tearDown(() async {
      await cubit.close();
      await db.close();
    });

    test('One-time Call in Notification Mode schedules once with phone payload',
        () async {
      final futureDate = DateTime.now().add(const Duration(days: 2));
      final dateStr =
          '${futureDate.year}-${futureDate.month.toString().padLeft(2, '0')}-${futureDate.day.toString().padLeft(2, '0')}';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      final call = CallReminderEntity(
        id: 'call-1',
        contactName: 'Dr. Mehta',
        phoneNumber: '+91 98765 00001',
        notes: 'Lab test follow-up',
        callTime: '14:30',
        frequency: CallFrequency.oneTime,
        scheduledDate: dateStr,
        reminderMode: ReminderMode.notification,
        createdAt: nowIso,
        updatedAt: nowIso,
      );

      await cubit.saveCallReminder(call);

      expect(spyNotif.scheduled.length, 1);
      final payload = jsonDecode(spyNotif.scheduled.first.payload!) as Map;
      expect(payload['type'], 'call_reminder');
      expect(payload['callId'], 'call-1');
      expect(payload['phoneNumber'], '+91 98765 00001');
      expect(spyBridge.scheduledAlarms, isEmpty);

      // Direct dialpad launch test via Cubit
      final opened = await cubit.openDialpadForCall(call);
      expect(opened, isTrue);
      expect(spyBridge.dialedNumbers, ['+91 98765 00001']);
    });

    test(
        'One-time & Daily Calls in Alarm Mode pass alarmKind="call", phoneNumber & DB bounds',
        () async {
      final futureDate = DateTime.now().add(const Duration(days: 3));
      final dateStr =
          '${futureDate.year}-${futureDate.month.toString().padLeft(2, '0')}-${futureDate.day.toString().padLeft(2, '0')}';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      final oneTimeAlarmCall = CallReminderEntity(
        id: 'call-ot-alarm',
        contactName: 'Client Priya',
        phoneNumber: '9876543210',
        callTime: '11:00',
        frequency: CallFrequency.oneTime,
        scheduledDate: dateStr,
        reminderMode: ReminderMode.alarm,
        createdAt: nowIso,
        updatedAt: nowIso,
      );

      await cubit.saveCallReminder(oneTimeAlarmCall);

      expect(spyBridge.scheduledAlarms.length, 1);
      final rec = spyBridge.scheduledAlarms.first;
      expect(rec.alarmKind, 'call');
      expect(rec.phoneNumber, '9876543210');
      expect(rec.startDate, dateStr);
      expect(rec.endDate, dateStr);
      expect(rec.isOneShot, isFalse); // Verified fail-closed via SQLite table!

      // Marking a one-time call as called marks completed, deactivates, and cancels alarm
      await cubit.markCalled('call-ot-alarm');
      final loaded = cubit.state as CallLoaded;
      final saved = loaded.calls.firstWhere((c) => c.id == 'call-ot-alarm');
      expect(saved.isCompleted, isTrue);
      expect(saved.isActive, isFalse);
      expect(spyBridge.cancelledEntities, contains('call-ot-alarm'));
    });

    test('Stopping or deleting a Daily Call cancels notifications and native alarms',
        () async {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final dailyCall = CallReminderEntity(
        id: 'call-daily',
        contactName: 'Mom',
        phoneNumber: '+91 91234 56789',
        callTime: '20:00',
        frequency: CallFrequency.daily,
        reminderMode: ReminderMode.alarm,
        createdAt: nowIso,
        updatedAt: nowIso,
      );

      await cubit.saveCallReminder(dailyCall);
      await cubit.toggleActiveStatus('call-daily', false);

      expect(spyBridge.stoppedEntities, contains('call-daily'));
      expect(spyBridge.cancelledEntities, contains('call-daily'));

      final loaded = cubit.state as CallLoaded;
      expect(loaded.calls.first.isActive, isFalse);

      await cubit.deleteCallReminder('call-daily');
      final afterDelete = cubit.state as CallLoaded;
      expect(afterDelete.calls, isEmpty);
    });

    test('reconcileCallReminders purges orphaned native & local call alerts',
        () async {
      spyNotif.pending = [
        PendingNotificationRequest(
          991,
          'Old Call',
          'Dial',
          jsonEncode({'type': 'call_reminder', 'callId': 'ghost-call'}),
        ),
      ];
      spyBridge.pendingNativeJson = [
        jsonEncode({
          'id': 882,
          'medicineId': 'ghost-native-call',
          'medicineName': 'Deleted Contact',
          'alarmKind': 'call',
          'triggerTimestamp':
              DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch,
        }),
      ];

      await callNotifService.reconcileCallReminders(const []);

      expect(spyNotif.cancelled, contains(991));
      expect(spyBridge.cancelledEntities, contains('ghost-native-call'));
    });

    test('NativeAlarmBridge.openDialpad sends phoneNumber to Android MethodChannel',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? invokedMethod;
      dynamic invokedArgs;

      messenger.setMockMethodCallHandler(
        const MethodChannel('com.keepremind.app/alarm_manager'),
        (call) async {
          invokedMethod = call.method;
          invokedArgs = call.arguments;
          return true;
        },
      );
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(
          const MethodChannel('com.keepremind.app/alarm_manager'),
          null,
        );
      });

      final result = await NativeAlarmBridge().openDialpad(' +91 99887 76655 ');
      expect(result, isTrue);
      expect(invokedMethod, 'openDialpad');
      expect(invokedArgs, {'phoneNumber': '+91 99887 76655'});
    });
  });
}
