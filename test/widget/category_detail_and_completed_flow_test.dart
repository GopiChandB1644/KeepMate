import 'dart:async';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:keepremind/app/router/app_routes.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/enums/item_enums.dart';
import 'package:keepremind/core/storage/document_integrity_service.dart';
import 'package:keepremind/core/storage/local_file_storage.dart';
import 'package:keepremind/features/call_alert/domain/entities/call_reminder_entity.dart'
    as call_domain;
import 'package:keepremind/features/call_alert/presentation/add_edit_call_page.dart';
import 'package:keepremind/features/call_alert/presentation/call_detail_page.dart';
import 'package:keepremind/features/call_alert/presentation/widgets/call_reminder_card.dart';
import 'package:keepremind/features/doc_alert/pages/doc_alert_page.dart';
import 'package:keepremind/features/doc_alert/pages/doc_detail_page.dart';
import 'package:keepremind/features/medicine_care/cubit/medicine_cubit.dart';
import 'package:keepremind/features/medicine_care/data/repositories/medicine_repository_impl.dart';
import 'package:keepremind/features/medicine_care/domain/entities/dose_log_entity.dart';
import 'package:keepremind/features/medicine_care/domain/entities/medicine_entity.dart';
import 'package:keepremind/features/medicine_care/presentation/medicine_detail_page.dart';
import 'package:keepremind/features/tracked_items/cubit/items_cubit.dart';
import 'package:keepremind/features/tracked_items/domain/entities/tracked_item_entity.dart';
import 'package:keepremind/features/tracked_items/domain/repositories/item_repository.dart';
import 'package:keepremind/features/tracked_items/pages/add_edit_item_page.dart';
import 'package:keepremind/features/tracked_items/pages/item_detail_page.dart';

class _FakeItemRepository implements ItemRepository {
  final List<TrackedItemEntity> items;
  final _ctrl = StreamController<List<TrackedItemEntity>>.broadcast();

  _FakeItemRepository(this.items) {
    Future.microtask(() => _ctrl.add(items));
  }

  @override
  Stream<List<TrackedItemEntity>> watchAllItems() => _ctrl.stream;
  @override
  Future<List<TrackedItemEntity>> getAllItems() async => items;
  @override
  Stream<List<TrackedItemEntity>> watchItemsByCategory(ItemCategory c) =>
      _ctrl.stream.map((l) => l.where((e) => e.category == c).toList());
  @override
  Future<List<TrackedItemEntity>> getItemsByCategory(ItemCategory c) async =>
      items.where((e) => e.category == c).toList();
  @override
  Future<TrackedItemEntity?> getItemById(String id) async =>
      items.cast<TrackedItemEntity?>().firstWhere((e) => e?.id == id, orElse: () => null);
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
  void dispose() => _ctrl.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('Category Detail Screens & Completed-State Button Rules', () {
    testWidgets(
        'Completed CallReminderCard hides Call & Mark Called buttons, taps go to CallDetailPage, 3-dots opens Edit',
        (tester) async {
      final nowUtc = DateTime.now().toUtc().toIso8601String();
      final completedCall = call_domain.CallReminderEntity(
        id: 'call-done',
        contactName: 'Completed Friend',
        phoneNumber: '+91 90000 11111',
        callTime: '10:30',
        frequency: call_domain.CallFrequency.oneTime,
        scheduledDate: '2026-12-01',
        isActive: false,
        isCompleted: true,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );
      final activeCall = call_domain.CallReminderEntity(
        id: 'call-active',
        contactName: 'Active Mom',
        phoneNumber: '+91 90000 22222',
        callTime: '19:30',
        frequency: call_domain.CallFrequency.daily,
        isActive: true,
        isCompleted: false,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: ListView(
                children: [
                  CallReminderCard(
                    key: const Key('completed_call_card'),
                    call: completedCall,
                    onTap: () =>
                        context.push(AppRoutes.callDetail, extra: completedCall),
                    onCallTap: () {},
                    onMarkCalled: () {},
                    onToggleActive: () {},
                    onEdit: () =>
                        context.push(AppRoutes.callAdd, extra: completedCall),
                    onDelete: () {},
                  ),
                  CallReminderCard(
                    key: const Key('active_call_card'),
                    call: activeCall,
                    onTap: () =>
                        context.push(AppRoutes.callDetail, extra: activeCall),
                    onCallTap: () {},
                    onMarkCalled: () {},
                    onToggleActive: () {},
                    onEdit: () =>
                        context.push(AppRoutes.callAdd, extra: activeCall),
                    onDelete: () {},
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.callDetail,
            builder: (_, state) => CallDetailPage(
              call: state.extra as call_domain.CallReminderEntity,
            ),
          ),
          GoRoute(
            path: AppRoutes.callAdd,
            builder: (_, state) => AddEditCallPage(
              existingCall: state.extra as call_domain.CallReminderEntity?,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      // Completed card must have zero Call or Mark Called buttons
      expect(
        find.descendant(
          of: find.byKey(const Key('completed_call_card')),
          matching: find.text('Call'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('completed_call_card')),
          matching: find.text('Mark Called'),
        ),
        findsNothing,
      );

      // Active card shows Call and Mark Called buttons
      expect(
        find.descendant(
          of: find.byKey(const Key('active_call_card')),
          matching: find.text('Call'),
        ),
        findsOneWidget,
      );

      // Tapping completed card opens CallDetailPage (NOT edit screen), with no action buttons
      await tester.tap(find.text('Completed Friend'));
      await tester.pumpAndSettle();
      expect(find.text('Call Alert Details'), findsOneWidget);
      expect(find.text('Edit Call Alert'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Call'), findsNothing);

      // Go back and use 3-dot Edit menu -> opens AddEditCallPage
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('active_call_card')),
          matching: find.byIcon(Icons.more_vert_rounded),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Call Alert'), findsOneWidget);
    });

    testWidgets(
        'DocAlertPage hides Renew button for completed/archived docs & opens DocDetailPage with no buttons',
        (tester) async {
      final now = DateTime.now();
      final futureDate =
          now.add(const Duration(days: 20)).toIso8601String().split('T').first;
      final archivedDoc = TrackedItemEntity(
        baseItem: TrackedItem(
          id: 'doc-archived',
          category: 'doc_alert',
          subcategory: 'document',
          title: 'Old Driving Licence',
          expiryDate: futureDate,
          status: 'archived',
          metadataJson: '{}',
          createdAt: now.toIso8601String(),
          updatedAt: now.toIso8601String(),
        ),
        documentDetails: const DocumentDetail(
          itemId: 'doc-archived',
          documentType: 'driving_licence',
          documentNumber: 'KA01-OLD',
          issuingAuthority: 'RTO',
        ),
      );
      final activeDoc = TrackedItemEntity(
        baseItem: TrackedItem(
          id: 'doc-active',
          category: 'doc_alert',
          subcategory: 'document',
          title: 'Active Passport',
          expiryDate: futureDate,
          status: 'active',
          metadataJson: '{}',
          createdAt: now.toIso8601String(),
          updatedAt: now.toIso8601String(),
        ),
      );

      final repo = _FakeItemRepository([archivedDoc, activeDoc]);
      final itemsCubit = ItemsCubit(repository: repo);
      addTearDown(() async {
        await itemsCubit.close();
        repo.dispose();
      });

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, __) => const DocAlertPage()),
          GoRoute(
            path: AppRoutes.docDetail,
            builder: (_, state) =>
                DocDetailPage(item: state.extra as TrackedItemEntity),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        BlocProvider<ItemsCubit>.value(
          value: itemsCubit,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Only 1 Renew button across the 2 docs (the active doc only, NOT archived)
      expect(find.text('Renew'), findsOneWidget);

      // Tap the archived/completed doc card -> navigates to DocDetailPage
      await tester.tap(find.text('Old Driving Licence'));
      await tester.pumpAndSettle();
      expect(find.text('Document validity & renewal details'), findsOneWidget);
      expect(find.text('KA01-OLD'), findsOneWidget);
      expect(find.text('Renew This Policy / Document'), findsNothing);
    });

    testWidgets(
        'ItemDetailPage hides action buttons for completed LifePocket bill',
        (tester) async {
      final now = DateTime.now();
      final paidBill = TrackedItemEntity(
        baseItem: TrackedItem(
          id: 'bill-paid',
          category: 'life_pocket',
          subcategory: 'bill',
          title: 'Paid Fiber Bill',
          dueDate: now.toIso8601String().split('T').first,
          status: 'completed',
          metadataJson: '{}',
          createdAt: now.toIso8601String(),
          updatedAt: now.toIso8601String(),
        ),
        billDetails: const BillDetail(
          itemId: 'bill-paid',
          providerName: 'ACT Fibernet',
          amount: 999,
          currencyCode: 'INR',
          paymentStatus: 'paid',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: ItemDetailPage(item: paidBill)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paid Fiber Bill'), findsWidgets);
      expect(find.text('Mark as Paid'), findsNothing);
    });

    testWidgets(
        'MedicineDetailPage shows action buttons for pending dose and hides them for completed dose',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final medRepo = MedicineRepositoryImpl(db: db);
      final medCubit = MedicineCubit(repository: medRepo);
      addTearDown(() async {
        await medCubit.close();
        await db.close();
      });

      final nowIso = DateTime.now().toIso8601String();
      final med = MedicineEntity(
        medicine: Medicine(
          id: 'med-detail-1',
          name: 'Vitamin D3',
          medicineType: 'tablet',
          dosage: '1 Tablet',
          instructions: 'after_food',
          doctorName: 'Meera',
          startDate: nowIso.split('T').first,
          isActive: true,
          reminderMode: 'notification',
          vibrationEnabled: true,
          snoozeDurationMinutes: 10,
          maximumRingingDurationMinutes: 10,
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
      );

      final pendingDose = DoseLogEntity(
        medicine: med,
        scheduledDate: nowIso.split('T').first,
        scheduledTime: '09:00',
        status: DoseStatus.pending,
      );
      final takenDose = DoseLogEntity(
        medicine: med,
        scheduledDate: nowIso.split('T').first,
        scheduledTime: '09:00',
        status: DoseStatus.taken,
        actionTime: nowIso,
      );

      await tester.pumpWidget(
        BlocProvider<MedicineCubit>.value(
          value: medCubit,
          child: MaterialApp(
            home: MedicineDetailPage(medicine: med, dose: pendingDose),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mark Taken'), findsOneWidget);
      expect(find.text('Skip Dose'), findsOneWidget);

      await tester.pumpWidget(
        BlocProvider<MedicineCubit>.value(
          value: medCubit,
          child: MaterialApp(
            home: MedicineDetailPage(medicine: med, dose: takenDose),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mark Taken'), findsNothing);
      expect(find.text('Skip Dose'), findsNothing);
      expect(find.text('Taken'), findsOneWidget);
    });

    testWidgets(
        'Identity Card (Aadhaar) makes expiry optional, hides Vehicle Reg No, and saves cleanly',
        (tester) async {
      final repo = _FakeItemRepository([]);
      final itemsCubit = ItemsCubit(repository: repo);
      final fileStorage =
          LocalFileStorage(integrityService: const DocumentIntegrityService());
      addTearDown(() async {
        await itemsCubit.close();
        repo.dispose();
      });

      final router = GoRouter(
        initialLocation: '/add',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(body: Text('RootHome')),
            routes: [
              GoRoute(
                path: 'add',
                builder: (_, __) => const AddEditItemPage(
                  initialSubcategory: ItemSubcategory.document,
                  initialTitle: 'Aadhaar Card',
                  initialNoExpiry: true,
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        RepositoryProvider<LocalFileStorage>.value(
          value: fileStorage,
          child: BlocProvider<ItemsCubit>.value(
            value: itemsCubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch defaults ON and Vehicle Registration Number is not shown for Aadhaar
      final switchTile =
          tester.widget<SwitchListTile>(find.byKey(const Key('no_expiry_switch')));
      expect(switchTile.value, isTrue);
      expect(find.text('Vehicle Registration Number'), findsNothing);

      // Save without picking an expiry date succeeds without blocking toast
      await tester.scrollUntilVisible(
        find.text('Save & Set Reminder'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save & Set Reminder'));
      await tester.pumpAndSettle();
      expect(find.text('Please select an expiry or due date'), findsNothing);
    });

    testWidgets(
        'Subscription form exposes real billing cycles and DocDetailPage handles lifetime docs cleanly',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: AddEditItemPage(initialSubcategory: ItemSubcategory.subscription),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Monthly'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('Quarterly'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);

      final nowIso = DateTime.now().toIso8601String();
      final aadhaarItem = TrackedItemEntity(
        baseItem: TrackedItem(
          id: 'doc-aadhaar-1',
          category: 'doc_alert',
          subcategory: 'document',
          title: 'Aadhaar Card',
          status: 'active',
          metadataJson: '{}',
          createdAt: nowIso,
          updatedAt: nowIso,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: DocDetailPage(item: aadhaarItem)),
      );
      await tester.pumpAndSettle();
      expect(find.text('No expiry (Lifetime ID)'), findsOneWidget);
      expect(find.text('Renew This Policy / Document'), findsNothing);
    });
  });
}
