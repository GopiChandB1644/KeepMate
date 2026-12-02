import 'dart:async';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keepremind/app/router/app_routes.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/enums/item_enums.dart';
import 'package:keepremind/core/notifications/notification_service.dart';
import 'package:keepremind/features/call_alert/cubit/call_cubit.dart';
import 'package:keepremind/features/call_alert/domain/entities/call_reminder_entity.dart';
import 'package:keepremind/features/call_alert/domain/repositories/call_reminder_repository.dart';
import 'package:keepremind/features/call_alert/presentation/call_alert_page.dart';
import 'package:keepremind/features/call_alert/presentation/widgets/call_reminder_card.dart';
import 'package:keepremind/features/call_alert/services/call_notification_service.dart';
import 'package:keepremind/features/doc_alert/pages/doc_alert_page.dart';
import 'package:keepremind/features/home/pages/home_page.dart';
import 'package:keepremind/features/life_pocket/pages/life_pocket_page.dart';
import 'package:keepremind/features/medicine_care/cubit/medicine_cubit.dart';
import 'package:keepremind/features/medicine_care/data/repositories/medicine_repository_impl.dart';
import 'package:keepremind/features/tracked_items/cubit/items_cubit.dart';
import 'package:keepremind/features/tracked_items/domain/entities/tracked_item_entity.dart';
import 'package:keepremind/features/tracked_items/domain/repositories/item_repository.dart';

class _InMemoryItemRepo implements ItemRepository {
  final _controller = StreamController<List<TrackedItemEntity>>.broadcast();
  final List<TrackedItemEntity> items;
  _InMemoryItemRepo(this.items) {
    Future.microtask(() => _controller.add(items));
  }

  @override
  Stream<List<TrackedItemEntity>> watchAllItems() => _controller.stream;

  @override
  Future<List<TrackedItemEntity>> getAllItems() async => items;

  @override
  Stream<List<TrackedItemEntity>> watchItemsByCategory(ItemCategory category) =>
      _controller.stream
          .map((list) => list.where((i) => i.category == category).toList());

  @override
  Future<List<TrackedItemEntity>> getItemsByCategory(
          ItemCategory category) async =>
      items.where((i) => i.category == category).toList();

  @override
  Future<TrackedItemEntity?> getItemById(String id) async =>
      items.where((e) => e.id == id).firstOrNull;

  @override
  Future<void> addItem({
    required TrackedItemsCompanion item,
    BillDetailsCompanion? bill,
    WarrantyDetailsCompanion? warranty,
    InsuranceDetailsCompanion? insurance,
    SubscriptionDetailsCompanion? subscription,
    PurchaseDetailsCompanion? purchase,
    GroceryDetailsCompanion? grocery,
    DocumentDetailsCompanion? document,
    List<ItemDocumentsCompanion> documents = const [],
    List<int> reminderOffsets = const [],
    String reminderTime = '09:00',
  }) async {}

  @override
  Future<void> updateItem({
    required TrackedItemsCompanion item,
    BillDetailsCompanion? bill,
    WarrantyDetailsCompanion? warranty,
    InsuranceDetailsCompanion? insurance,
    SubscriptionDetailsCompanion? subscription,
    PurchaseDetailsCompanion? purchase,
    GroceryDetailsCompanion? grocery,
    DocumentDetailsCompanion? document,
    List<ItemDocumentsCompanion>? newDocuments,
    List<int>? reminderOffsets,
    String? reminderTime,
  }) async {}

  @override
  Future<void> deleteItem(String id) async {}

  @override
  Future<void> updateItemStatus(String id, ItemStatus status) async {}

  @override
  Future<String> renewItem({
    required String oldItemId,
    required DateTime newExpiryDate,
    DateTime? newStartDate,
    String? newDocumentNumber,
    double? newAmount,
    List<ItemDocumentsCompanion>? newDocuments,
  }) async =>
      'renewed';

  @override
  Future<List<TrackedItemEntity>> searchItems(String query) async => items;

  @override
  Future<List<ItemHistoryData>> getItemHistory(String itemId) async => [];

  void dispose() => _controller.close();
}

class _InMemoryCallRepo implements CallReminderRepository {
  final List<CallReminderEntity> _calls;
  _InMemoryCallRepo(this._calls);

  @override
  Future<List<CallReminderEntity>> getAllCallReminders() async =>
      List.unmodifiable(_calls);

  @override
  Future<CallReminderEntity?> getCallReminderById(String id) async =>
      _calls.where((c) => c.id == id).firstOrNull;

  @override
  Future<void> markCalled(String id, {required DateTime calledAt}) async {}

  @override
  Future<void> saveCallReminder(CallReminderEntity callReminder) async {
    _calls.removeWhere((c) => c.id == callReminder.id);
    _calls.add(callReminder);
  }

  @override
  Future<void> setActiveStatus(String id, bool isActive) async {}

  @override
  Future<void> softDeleteCallReminder(String id) async {
    _calls.removeWhere((c) => c.id == id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Home Active/Upcoming Filter & Call Popup Menu Type Tests', () {
    late AppDatabase db;
    late MedicineCubit medCubit;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      medCubit = MedicineCubit(repository: MedicineRepositoryImpl(db: db));
    });

    tearDown(() async {
      await medCubit.close();
      await db.close();
    });

    testWidgets(
        'One-time CallAlert shows Stop Call Alert while Daily Call shows Stop Daily Call',
        (tester) async {
      final nowUtc = DateTime.now().toUtc().toIso8601String();
      final oneTimeCall = CallReminderEntity(
        id: 'c-ot',
        contactName: 'Friend Kiran',
        phoneNumber: '+91 90000 11111',
        callTime: '18:00',
        frequency: CallFrequency.oneTime,
        scheduledDate: '2026-12-10',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );
      final dailyCall = CallReminderEntity(
        id: 'c-d',
        contactName: 'Amma',
        phoneNumber: '+91 90000 22222',
        callTime: '20:00',
        frequency: CallFrequency.daily,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                CallReminderCard(
                  key: const ValueKey('ot_card'),
                  call: oneTimeCall,
                  onTap: () {},
                  onCallTap: () {},
                  onMarkCalled: () {},
                  onToggleActive: () {},
                  onEdit: () {},
                  onDelete: () {},
                ),
                CallReminderCard(
                  key: const ValueKey('daily_card'),
                  call: dailyCall,
                  onTap: () {},
                  onCallTap: () {},
                  onMarkCalled: () {},
                  onToggleActive: () {},
                  onEdit: () {},
                  onDelete: () {},
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('ot_card')),
        matching: find.byIcon(Icons.more_vert_rounded),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Stop Call Alert'), findsOneWidget);
      expect(find.text('Stop Daily Call'), findsNothing);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('daily_card')),
        matching: find.byIcon(Icons.more_vert_rounded),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Stop Daily Call'), findsOneWidget);
    });

    testWidgets(
        'Home shows only active/upcoming items across all categories while View All shows completed items too',
        (tester) async {
      final now = DateTime.now();
      final futureDate =
          now.add(const Duration(days: 5)).toIso8601String().split('T').first;
      final nowIso = now.toUtc().toIso8601String();

      final itemsRepo = _InMemoryItemRepo([
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'bill-active',
            category: 'life_pocket',
            subcategory: 'bill',
            title: 'Active Fiber Bill',
            dueDate: futureDate,
            status: 'active',
            metadataJson: '{}',
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        ),
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'bill-paid',
            category: 'life_pocket',
            subcategory: 'bill',
            title: 'Completed Paid Rent',
            dueDate: futureDate,
            status: 'completed',
            metadataJson: '{}',
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        ),
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'doc-active',
            category: 'doc_alert',
            subcategory: 'document',
            title: 'Active Passport',
            expiryDate: futureDate,
            status: 'active',
            metadataJson: '{}',
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        ),
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'doc-archived',
            category: 'doc_alert',
            subcategory: 'document',
            title: 'Archived Old RC',
            expiryDate: futureDate,
            status: 'archived',
            metadataJson: '{}',
            createdAt: nowIso,
            updatedAt: nowIso,
          ),
        ),
      ]);

      final itemsCubit = ItemsCubit(repository: itemsRepo);
      final callRepo = _InMemoryCallRepo([
        CallReminderEntity(
          id: 'call-active',
          contactName: 'Upcoming Friend',
          phoneNumber: '9876543210',
          callTime: '19:00',
          frequency: CallFrequency.oneTime,
          scheduledDate: futureDate,
          isActive: true,
          isCompleted: false,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
        CallReminderEntity(
          id: 'call-completed',
          contactName: 'Completed Friend Call',
          phoneNumber: '9876543211',
          callTime: '10:00',
          frequency: CallFrequency.oneTime,
          scheduledDate: futureDate,
          isActive: false,
          isCompleted: true,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
      ]);
      final callCubit = CallCubit(
        repository: callRepo,
        notificationService:
            CallNotificationService(notificationService: NotificationService()),
      );
      await callCubit.loadCalls();

      addTearDown(() async {
        await itemsCubit.close();
        itemsRepo.dispose();
        await callCubit.close();
      });

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomePage()),
          GoRoute(
              path: AppRoutes.lifePocket,
              builder: (_, __) => const LifePocketPage()),
          GoRoute(
              path: AppRoutes.callAlert,
              builder: (_, __) => const CallAlertPage()),
          GoRoute(
              path: AppRoutes.docAlert,
              builder: (_, __) => const DocAlertPage()),
        ],
      );
      addTearDown(router.dispose);

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ItemsCubit>.value(value: itemsCubit),
            BlocProvider<MedicineCubit>.value(value: medCubit),
            BlocProvider<CallCubit>.value(value: callCubit),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final mainScrollable = find.byType(Scrollable).first;

      // 1. LifePocket on Home hides Completed Paid Rent, View All shows it
      await tester.scrollUntilVisible(find.text('Active Fiber Bill').first, 120,
          scrollable: mainScrollable);
      expect(find.text('Active Fiber Bill'), findsAtLeastNWidgets(1));
      expect(find.text('Completed Paid Rent'), findsNothing);
      await tester.scrollUntilVisible(find.text('View All'), -120,
          scrollable: mainScrollable);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View All'));
      await tester.pumpAndSettle();
      expect(find.text('Completed Paid Rent'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();

      // 2. CallAlert on Home hides Completed Friend Call, View All shows it
      await tester.scrollUntilVisible(find.text('CallAlert'), -120,
          scrollable: mainScrollable);
      await tester.tap(find.text('CallAlert'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Upcoming Friend').first, 120,
          scrollable: mainScrollable);
      expect(find.text('Upcoming Friend'), findsOneWidget);
      expect(find.text('Completed Friend Call'), findsNothing);
      await tester.scrollUntilVisible(find.text('View All'), -120,
          scrollable: mainScrollable);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View All'));
      await tester.pumpAndSettle();
      expect(find.text('Completed Friend Call'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();

      // 3. DocAlert on Home hides Archived Old RC, View All shows it
      await tester.scrollUntilVisible(find.text('DocAlert'), -120,
          scrollable: mainScrollable);
      await tester.tap(find.text('DocAlert'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Active Passport').first, 120,
          scrollable: mainScrollable);
      expect(find.text('Active Passport'), findsAtLeastNWidgets(1));
      expect(find.text('Archived Old RC'), findsNothing);
      await tester.scrollUntilVisible(find.text('View All'), -120,
          scrollable: mainScrollable);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View All'));
      await tester.pumpAndSettle();
      expect(find.text('Archived Old RC'), findsOneWidget);
    });
  });
}
