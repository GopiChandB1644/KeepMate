import 'dart:convert';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/notifications/notification_service.dart';
import 'package:keepremind/features/medicine_care/cubit/medicine_cubit.dart';
import 'package:keepremind/features/medicine_care/data/repositories/medicine_repository_impl.dart';
import 'package:keepremind/features/medicine_care/services/medicine_notification_service.dart';
import 'package:keepremind/features/medicine_care/services/native_alarm_bridge.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class _FakeNotificationService extends NotificationService {
  final List<({int id, dynamic matchComponents, tz.TZDateTime scheduledDate})>
      scheduledCalls = [];
  final List<int> cancelledIds = [];
  List<PendingNotificationRequest> pendingRequests = [];

  @override
  Future<void> init() async {}

  @override
  Future<bool> scheduleZonedNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required dynamic notificationDetails,
    dynamic matchDateTimeComponents,
    String? payload,
  }) async {
    scheduledCalls.add((
      id: id,
      matchComponents: matchDateTimeComponents,
      scheduledDate: scheduledDate,
    ));
    return true;
  }

  @override
  Future<void> cancel(int id) async {
    cancelledIds.add(id);
  }

  @override
  Future<List<PendingNotificationRequest>> getPendingNotifications() async =>
      pendingRequests;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late MedicineRepositoryImpl repo;
  late _FakeNotificationService fakeNotif;
  late MedicineNotificationService notifService;
  final List<MethodCall> nativeCalls = [];
  List<String> mockPendingNativeAlarms = [];

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Calcutta'));
  });

  setUp(() {
    nativeCalls.clear();
    mockPendingNativeAlarms = [];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.keepremind.app/alarm_manager'),
      (call) async {
        nativeCalls.add(call);
        switch (call.method) {
          case 'scheduleAlarm':
          case 'cancelAlarm':
          case 'cancelMedicineAlarms':
          case 'cancelAllAlarms':
          case 'stopActiveAlarm':
            return true;
          case 'getPendingNativeAlarms':
            return mockPendingNativeAlarms;
          case 'getPendingAlarmActions':
            return <Map<String, dynamic>>[];
          default:
            return true;
        }
      },
    );

    db = AppDatabase(NativeDatabase.memory());
    repo = MedicineRepositoryImpl(db: db);
    fakeNotif = _FakeNotificationService();
    notifService = MedicineNotificationService(
      notificationService: fakeNotif,
      nativeAlarmBridge: NativeAlarmBridge(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  String fmtDate(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  test('Alarm Mode forwards startDate, endDate, daysOfWeek, and isOneShot=false',
      () async {
    final today = DateTime.now();
    final end = today.add(const Duration(days: 5));
    final startStr = fmtDate(today);
    final endStr = fmtDate(end);

    await repo.saveMedicine(
      medicine: MedicinesCompanion.insert(
        id: 'med-bounds',
        name: 'Azithromycin',
        medicineType: 'tablet',
        dosage: '500 mg',
        instructions: 'after_food',
        startDate: startStr,
        endDate: Value(endStr),
        reminderMode: const Value('alarm'),
        createdAt: today.toIso8601String(),
        updatedAt: today.toIso8601String(),
      ),
      schedules: [
        MedicineSchedulesCompanion.insert(
          id: 'sched-bounds',
          medicineId: 'med-bounds',
          doseTime: '23:55',
          daysOfWeek: const Value('1,2,3,4,5,6,7'),
          createdAt: today.toIso8601String(),
        ),
      ],
    );

    final med = (await repo.getMedicineById('med-bounds'))!;
    await notifService.scheduleMedicineSchedules(med);

    final call =
        nativeCalls.singleWhere((c) => c.method == 'scheduleAlarm');
    expect(call.arguments['startDate'], startStr);
    expect(call.arguments['endDate'], endStr);
    expect(call.arguments['daysOfWeek'], '1,2,3,4,5,6,7');
    expect(call.arguments['isOneShot'], isFalse);
  });

  test(
      'Notification Mode with endDate schedules bounded discrete occurrences without DateTimeComponents.time',
      () async {
    final now = tz.TZDateTime.now(tz.local);
    final startDate = now.add(const Duration(days: 1));
    final endDate = now.add(const Duration(days: 3));

    await repo.saveMedicine(
      medicine: MedicinesCompanion.insert(
        id: 'med-bounded-notif',
        name: 'Cefixime',
        medicineType: 'tablet',
        dosage: '200 mg',
        instructions: 'after_food',
        startDate: fmtDate(startDate),
        endDate: Value(fmtDate(endDate)),
        reminderMode: const Value('notification'),
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      ),
      schedules: [
        MedicineSchedulesCompanion.insert(
          id: 'sched-bn',
          medicineId: 'med-bounded-notif',
          doseTime: '09:00',
          createdAt: now.toIso8601String(),
        ),
      ],
    );

    final med = (await repo.getMedicineById('med-bounded-notif'))!;
    final ids = await notifService.scheduleMedicineSchedules(med);

    // 3 days inclusive: day+1, day+2, day+3
    expect(ids.length, 3);
    expect(fakeNotif.scheduledCalls.length, 3);
    expect(
      fakeNotif.scheduledCalls.every((c) => c.matchComponents == null),
      isTrue,
    );
    expect(fakeNotif.scheduledCalls.first.scheduledDate.day, startDate.day);

    // Cancelling cleans up all bounded notification IDs
    fakeNotif.cancelledIds.clear();
    await notifService.cancelMedicineSchedules(med.id, med.schedules);
    for (final id in ids) {
      expect(fakeNotif.cancelledIds.contains(id), isTrue);
    }
  });

  test(
      'setMedicineActive(false) stops active ring, cancels native & local alarms, and excludes from daily doses',
      () async {
    final cubit = MedicineCubit(
      repository: repo,
      notificationService: notifService,
    );
    final now = DateTime.now();

    await cubit.saveMedicine(
      medicine: MedicinesCompanion.insert(
        id: 'med-stop',
        name: 'Dolo 650',
        medicineType: 'tablet',
        dosage: '650 mg',
        instructions: 'after_food',
        startDate: fmtDate(now),
        reminderMode: const Value('alarm'),
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      ),
      schedules: [
        MedicineSchedulesCompanion.insert(
          id: 'sched-stop',
          medicineId: 'med-stop',
          doseTime: '23:50',
          createdAt: now.toIso8601String(),
        ),
      ],
    );

    expect((await repo.getDosesForDate(now)).length, 1);

    nativeCalls.clear();
    fakeNotif.cancelledIds.clear();
    await cubit.setMedicineActive('med-stop', false);

    final med = await repo.getMedicineById('med-stop');
    expect(med!.isActive, isFalse);
    expect((await repo.getDosesForDate(now)).isEmpty, isTrue);

    expect(
      nativeCalls.any((c) =>
          c.method == 'stopActiveAlarm' &&
          c.arguments?['medicineId'] == 'med-stop'),
      isTrue,
    );
    expect(
      nativeCalls.any((c) =>
          c.method == 'cancelMedicineAlarms' &&
          c.arguments['medicineId'] == 'med-stop'),
      isTrue,
    );

    // Resuming re-schedules the alarm
    nativeCalls.clear();
    await cubit.setMedicineActive('med-stop', true);
    expect(
      nativeCalls.any((c) =>
          c.method == 'scheduleAlarm' &&
          c.arguments['medicineId'] == 'med-stop'),
      isTrue,
    );

    await cubit.close();
  });

  test(
      'reconcileMedicines purges orphaned native alarms for deleted/inactive meds but preserves one-shot test alarm',
      () async {
    final now = DateTime.now();
    await repo.saveMedicine(
      medicine: MedicinesCompanion.insert(
        id: 'med-paused',
        name: 'Paused Med',
        medicineType: 'tablet',
        dosage: '10 mg',
        instructions: 'after_food',
        startDate: fmtDate(now),
        isActive: const Value(false),
        reminderMode: const Value('alarm'),
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      ),
      schedules: [
        MedicineSchedulesCompanion.insert(
          id: 'sched-p',
          medicineId: 'med-paused',
          doseTime: '08:00',
          createdAt: now.toIso8601String(),
        ),
      ],
    );

    mockPendingNativeAlarms = [
      jsonEncode({
        'id': 111,
        'medicineId': 'med-deleted-missing',
        'medicineName': 'Deleted Med',
        'isOneShot': false,
      }),
      jsonEncode({
        'id': 222,
        'medicineId': 'med-paused',
        'medicineName': 'Paused Med',
        'isOneShot': false,
      }),
      jsonEncode({
        'id': 999991,
        'medicineId': 'test-alarm-diag',
        'medicineName': 'Paracetamol',
        'isOneShot': true,
      }),
    ];

    final allMeds = await repo.getAllMedicines();
    await notifService.reconcileMedicines(allMeds);

    final cancelledMedIds = nativeCalls
        .where((c) => c.method == 'cancelMedicineAlarms')
        .map((c) => c.arguments['medicineId'])
        .toSet();

    expect(cancelledMedIds.contains('med-deleted-missing'), isTrue);
    expect(cancelledMedIds.contains('med-paused'), isTrue);
    expect(cancelledMedIds.contains('test-alarm-diag'), isFalse);
  });

  test(
      'reconcileMedicines([]) with empty DB purges both orphaned native alarms and local notifications',
      () async {
    mockPendingNativeAlarms = [
      jsonEncode({
        'id': 501,
        'medicineId': 'reinstall-orphan-med',
        'medicineName': 'Old Prescription',
        'isOneShot': false,
      }),
    ];

    fakeNotif.pendingRequests = [
      PendingNotificationRequest(
        701,
        'Time for medicine: Old Med',
        '1 tablet',
        jsonEncode({'type': 'medicine_dose', 'medicineId': 'reinstall-orphan-med'}),
      ),
      PendingNotificationRequest(
        702,
        'Reminder: Old Med',
        'Snoozed',
        jsonEncode({'type': 'medicine_snooze', 'medicineId': 'reinstall-orphan-med'}),
      ),
      const PendingNotificationRequest(
        703,
        'Bill Due',
        'Electricity',
        'bill-item-123',
      ),
    ];

    await notifService.reconcileMedicines(const []);

    final cancelledMedIds = nativeCalls
        .where((c) => c.method == 'cancelMedicineAlarms')
        .map((c) => c.arguments['medicineId'])
        .toSet();
    expect(cancelledMedIds.contains('reinstall-orphan-med'), isTrue);
    expect(fakeNotif.cancelledIds, containsAll([701, 702]));
    expect(fakeNotif.cancelledIds.contains(703), isFalse);
  });
}
