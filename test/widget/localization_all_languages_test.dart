import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keepremind/app/shell/main_shell.dart';
import 'package:keepremind/core/backup/backup_export_service.dart';
import 'package:keepremind/core/backup/backup_import_service.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/design_system/app_theme.dart';
import 'package:keepremind/core/enums/item_enums.dart';
import 'package:keepremind/core/localization/app_languages.dart';
import 'package:keepremind/core/localization/app_strings.dart';
import 'package:keepremind/core/notifications/notification_service.dart';
import 'package:keepremind/core/notifications/reminder_recovery_service.dart';
import 'package:keepremind/core/notifications/reminder_scheduler.dart';
import 'package:keepremind/core/storage/local_file_storage.dart';
import 'package:keepremind/features/backup_restore/cubit/backup_cubit.dart';
import 'package:keepremind/features/backup_restore/pages/backup_restore_page.dart';
import 'package:keepremind/features/categories/pages/categories_hub_page.dart';
import 'package:keepremind/features/doc_alert/pages/doc_alert_page.dart';
import 'package:keepremind/features/doc_alert/pages/doc_detail_page.dart';
import 'package:keepremind/features/document_vault/cubit/vault_cubit.dart';
import 'package:keepremind/features/document_vault/pages/vault_page.dart';
import 'package:keepremind/features/call_alert/cubit/call_cubit.dart';
import 'package:keepremind/features/call_alert/data/repositories/call_reminder_repository_impl.dart';
import 'package:keepremind/features/call_alert/domain/entities/call_reminder_entity.dart'
    as call_domain;
import 'package:keepremind/features/call_alert/presentation/add_edit_call_page.dart';
import 'package:keepremind/features/call_alert/presentation/call_alert_page.dart';
import 'package:keepremind/features/call_alert/presentation/call_detail_page.dart';
import 'package:keepremind/features/call_alert/services/call_notification_service.dart';
import 'package:keepremind/features/home/pages/home_page.dart';
import 'package:keepremind/features/life_pocket/pages/life_pocket_page.dart';
import 'package:keepremind/features/medicine_care/cubit/medicine_cubit.dart';
import 'package:keepremind/features/medicine_care/data/repositories/medicine_repository_impl.dart';
import 'package:keepremind/features/medicine_care/domain/entities/dose_log_entity.dart';
import 'package:keepremind/features/medicine_care/domain/entities/medicine_entity.dart';
import 'package:keepremind/features/medicine_care/domain/repositories/medicine_repository.dart';
import 'package:keepremind/features/medicine_care/presentation/add_edit_medicine_page.dart';
import 'package:keepremind/features/medicine_care/presentation/caregiver_contacts_page.dart';
import 'package:keepremind/features/medicine_care/presentation/medicine_detail_page.dart';
import 'package:keepremind/features/medicine_care/presentation/medicine_history_page.dart';
import 'package:keepremind/features/medicine_care/presentation/today_schedule_page.dart';
import 'package:keepremind/features/medicine_care/services/medicine_voice_service.dart';
import 'package:keepremind/features/search/pages/search_page.dart';
import 'package:keepremind/features/settings/cubit/settings_cubit.dart';
import 'package:keepremind/features/settings/pages/faq_page.dart';
import 'package:keepremind/features/settings/pages/language_page.dart';
import 'package:keepremind/features/settings/pages/settings_page.dart';
import 'package:keepremind/features/tracked_items/cubit/items_cubit.dart';
import 'package:keepremind/features/tracked_items/domain/entities/tracked_item_entity.dart';
import 'package:keepremind/features/tracked_items/domain/repositories/item_repository.dart';
import 'package:keepremind/features/tracked_items/pages/add_edit_item_page.dart';
import 'package:keepremind/features/tracked_items/pages/item_detail_page.dart';
import 'package:keepremind/features/tracked_items/pages/renewal_flow_page.dart';

class _MemoryTranslationAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _MemoryTranslationAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    return Map<String, dynamic>.from(
      translations[locale.languageCode] ?? const {},
    );
  }
}

class _FakeItemRepository implements ItemRepository {
  final _controller = StreamController<List<TrackedItemEntity>>.broadcast();
  final List<TrackedItemEntity> _items;

  _FakeItemRepository(this._items) {
    Future.microtask(() => _controller.add(_items));
  }

  @override
  Stream<List<TrackedItemEntity>> watchAllItems() => _controller.stream;

  @override
  Future<List<TrackedItemEntity>> getAllItems() async => _items;

  @override
  Stream<List<TrackedItemEntity>> watchItemsByCategory(ItemCategory category) =>
      _controller.stream
          .map((list) => list.where((i) => i.category == category).toList());

  @override
  Future<List<TrackedItemEntity>> getItemsByCategory(
          ItemCategory category) async =>
      _items.where((i) => i.category == category).toList();

  @override
  Future<TrackedItemEntity?> getItemById(String id) async => _items
      .cast<TrackedItemEntity?>()
      .firstWhere((i) => i?.id == id, orElse: () => null);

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
      'renewed-id';

  @override
  Future<List<TrackedItemEntity>> searchItems(String query) async => _items;

  @override
  Future<List<ItemHistoryData>> getItemHistory(String itemId) async => [];

  void dispose() {
    _controller.close();
  }
}

void main() {
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  TestWidgetsFlutterBinding.ensureInitialized();

  final tempRoot = Directory.systemTemp.createTempSync('keepremind_l10n_test_');
  final docsDir = Directory('${tempRoot.path}/docs')..createSync(recursive: true);
  final Map<String, Map<String, dynamic>> preloadedTranslations = {};

  setUpAll(() async {
    for (final lang in AppLanguages.supportedLanguages) {
      final file = File('assets/translations/${lang.languageCode}.json');
      preloadedTranslations[lang.languageCode] =
          json.decode(file.readAsStringSync()) as Map<String, dynamic>;
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/shared_preferences'),
      (call) async {
        if (call.method == 'getAll') return <String, Object>{};
        return true;
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => docsDir.path,
    );
    EasyLocalization.logger.enableLevels = [];
    await EasyLocalization.ensureInitialized();
  });

  tearDownAll(() {
    if (tempRoot.existsSync()) {
      tempRoot.deleteSync(recursive: true);
    }
  });

  group('Translation JSON Integrity & Parity', () {
    test('All 6 translation files exist, parse cleanly, and share exact keys & placeholders', () {
      final enJson = json.decode(
        File('assets/translations/en.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final enKeys = enJson.keys.toSet();
      final placeholderRegex = RegExp(r'\{[^}]+\}');

      expect(AppLanguages.supportedLanguages.length, 6);
      expect(
        AppLanguages.supportedLanguages.map((e) => e.languageCode).toList(),
        ['en', 'hi', 'te', 'ta', 'kn', 'ml'],
      );

      for (final lang in AppLanguages.supportedLanguages) {
        final file = File('assets/translations/${lang.languageCode}.json');
        expect(file.existsSync(), isTrue,
            reason: 'Missing ${lang.languageCode}.json');
        final map = json.decode(file.readAsStringSync()) as Map<String, dynamic>;

        expect(map.keys.toSet(), equals(enKeys),
            reason: 'Key mismatch in ${lang.languageCode}.json');

        for (final key in enKeys) {
          final val = map[key] as String?;
          expect(val, isNotNull);
          expect(val!.trim().isNotEmpty, isTrue,
              reason: 'Empty translation for "$key" in ${lang.languageCode}');

          final enPlaceholders = placeholderRegex
              .allMatches(enJson[key] as String)
              .map((m) => m.group(0)!)
              .toSet();
          final langPlaceholders = placeholderRegex
              .allMatches(val)
              .map((m) => m.group(0)!)
              .toSet();
          expect(langPlaceholders, equals(enPlaceholders),
              reason:
                  'Placeholder mismatch for "$key" in ${lang.languageCode}');
        }
      }
    });
  });

  group('Multi-Locale UI Rendering & Zero Overflow Audit (360x800)', () {
    late AppDatabase db;
    late MedicineRepositoryImpl medRepo;
    late MedicineCubit medCubit;
    late CallReminderRepositoryImpl callRepo;
    late CallCubit callCubit;
    late _FakeItemRepository itemRepo;
    late ItemsCubit itemsCubit;
    late SettingsCubit settingsCubit;
    late VaultCubit vaultCubit;
    late BackupCubit backupCubit;
    late LocalFileStorage fileStorage;
    late NotificationService notifService;
    late List<TrackedItemEntity> sampleItems;
    late MedicineEntity sampleMedicine;
    late call_domain.CallReminderEntity sampleCall;
    late List<DoseLogEntity> sampleHistory;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      fileStorage = LocalFileStorage();
      notifService = NotificationService();
      medRepo = MedicineRepositoryImpl(db: db);
      medCubit = MedicineCubit(repository: medRepo);
      callRepo = CallReminderRepositoryImpl(db: db);
      callCubit = CallCubit(
        repository: callRepo,
        notificationService:
            CallNotificationService(notificationService: notifService),
      );
      final nowUtc = DateTime.now().toUtc().toIso8601String();
      sampleCall = call_domain.CallReminderEntity(
        id: 'call-sample-1',
        contactName: 'Amma (Mother)',
        phoneNumber: '+91 98765 43210',
        notes: 'Evening wellness check-in call',
        callTime: '19:30',
        frequency: call_domain.CallFrequency.daily,
        reminderMode: call_domain.ReminderMode.alarm,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      );
      await callRepo.saveCallReminder(sampleCall);
      await callCubit.loadCalls();
      settingsCubit = SettingsCubit(database: db, fileStorage: fileStorage);
      vaultCubit = VaultCubit(database: db, fileStorage: fileStorage);
      backupCubit = BackupCubit(
        exportService: BackupExportService(database: db),
        importService: BackupImportService(
          database: db,
          recoveryService: ReminderRecoveryService(
            database: db,
            scheduler: ReminderScheduler(
              notificationService: notifService,
            ),
          ),
        ),
        database: db,
      );
      await settingsCubit.loadSettings();
      await backupCubit.loadHistory();

      final now = DateTime.now();
      final todayDate =
          DateTime(now.year, now.month, now.day).toIso8601String().split('T').first;
      final soonDate = now
          .add(const Duration(days: 3))
          .toIso8601String()
          .split('T')
          .first;
      final activeDate = now
          .add(const Duration(days: 20))
          .toIso8601String()
          .split('T')
          .first;

      sampleItems = [
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'bill-1',
            category: 'life_pocket',
            subcategory: 'bill',
            title: 'Monthly Electricity & Fiber Internet Bill',
            dueDate: todayDate,
            status: 'active',
            metadataJson: '{}',
            createdAt: now.toIso8601String(),
            updatedAt: now.toIso8601String(),
          ),
          billDetails: const BillDetail(
            itemId: 'bill-1',
            providerName: 'BESCOM',
            accountNumber: 'AC-998877',
            amount: 1450,
            currencyCode: 'INR',
            paymentStatus: 'pending',
          ),
        ),
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'grocery-1',
            category: 'fresh_check',
            subcategory: 'grocery',
            title: 'Organic A2 Cow Milk & Yogurt',
            expiryDate: soonDate,
            status: 'active',
            metadataJson: '{}',
            createdAt: now.toIso8601String(),
            updatedAt: now.toIso8601String(),
          ),
          groceryDetails: const GroceryDetail(
            itemId: 'grocery-1',
            productName: 'Organic A2 Cow Milk & Yogurt',
            storageLocation: 'fridge',
            quantityRemaining: 2,
            quantityUnit: 'litres',
          ),
        ),
        TrackedItemEntity(
          baseItem: TrackedItem(
            id: 'doc-1',
            category: 'doc_alert',
            subcategory: 'document',
            title: 'Four Wheeler Driving Licence',
            expiryDate: activeDate,
            status: 'active',
            metadataJson: '{}',
            createdAt: now.toIso8601String(),
            updatedAt: now.toIso8601String(),
          ),
          documentDetails: const DocumentDetail(
            itemId: 'doc-1',
            documentType: 'driving_licence',
            documentNumber: 'KA01-20260001234',
            issuingAuthority: 'RTO',
          ),
        ),
      ];

      itemRepo = _FakeItemRepository(sampleItems);
      itemsCubit = ItemsCubit(repository: itemRepo);

      await medCubit.saveMedicine(
        medicine: MedicinesCompanion(
          id: const drift.Value('med-1'),
          name: const drift.Value('Metformin SR 500mg'),
          medicineType: const drift.Value('tablet'),
          dosage: const drift.Value('1 Tablet (500 mg)'),
          instructions: const drift.Value('after_food'),
          doctorName: const drift.Value('Dr. Ramesh Kumar'),
          startDate: drift.Value(todayDate),
          endDate: drift.Value(soonDate),
          isActive: const drift.Value(true),
          reminderMode: const drift.Value('alarm'),
          vibrationEnabled: const drift.Value(true),
          snoozeDurationMinutes: const drift.Value(10),
          maximumRingingDurationMinutes: const drift.Value(10),
          createdAt: drift.Value(now.toIso8601String()),
          updatedAt: drift.Value(now.toIso8601String()),
        ),
        schedules: [
          MedicineSchedulesCompanion(
            id: const drift.Value('sched-1'),
            medicineId: const drift.Value('med-1'),
            doseTime: const drift.Value('23:55'),
            doseLabel: const drift.Value('Night'),
            daysOfWeek: const drift.Value('1,2,3,4,5,6,7'),
            reminderEnabled: const drift.Value(true),
            createdAt: drift.Value(now.toIso8601String()),
          ),
        ],
      );

      await medCubit.saveCaregiver(
        CaregiverContactsCompanion(
          id: const drift.Value('cg-1'),
          name: const drift.Value('Ananya Sharma'),
          relationship: const drift.Value('Daughter'),
          phoneOrEmail: const drift.Value('+91 98765 43210'),
          gracePeriodMinutes: const drift.Value(30),
          notifyUnconfirmed: const drift.Value(true),
          createdAt: drift.Value(now.toIso8601String()),
        ),
      );

      sampleMedicine = medCubit.state.medicines.first;
      sampleHistory = [
        DoseLogEntity(
          medicine: sampleMedicine,
          scheduledDate: todayDate,
          scheduledTime: '08:00',
          status: DoseStatus.taken,
          actionTime: now.toIso8601String(),
        ),
        DoseLogEntity(
          medicine: sampleMedicine,
          scheduledDate: todayDate,
          scheduledTime: '14:00',
          status: DoseStatus.skipped,
          skipReason: 'Fasting',
        ),
      ];
    });

    tearDown(() async {
      await itemsCubit.close();
      itemRepo.dispose();
      await medCubit.close();
      await callCubit.close();
      await settingsCubit.close();
      await vaultCubit.close();
      await backupCubit.close();
      await db.close();
    });

    Widget wrapWithLocale({
      required Locale locale,
      required String screenName,
      required Widget child,
    }) {
      return EasyLocalization(
        key: ValueKey('easy_${locale.languageCode}_$screenName'),
        supportedLocales: AppLanguages.supportedLocales,
        path: 'assets/translations',
        fallbackLocale: const Locale('en'),
        startLocale: locale,
        saveLocale: false,
        useOnlyLangCode: true,
        assetLoader: _MemoryTranslationAssetLoader(preloadedTranslations),
        child: Builder(
          builder: (locContext) {
            return MultiRepositoryProvider(
              providers: [
                RepositoryProvider<NotificationService>.value(value: notifService),
                RepositoryProvider<LocalFileStorage>.value(value: fileStorage),
                RepositoryProvider<MedicineRepository>.value(value: medRepo),
              ],
              child: MultiBlocProvider(
                providers: [
                  BlocProvider<ItemsCubit>.value(value: itemsCubit),
                  BlocProvider<MedicineCubit>.value(value: medCubit),
                  BlocProvider<CallCubit>.value(value: callCubit),
                  BlocProvider<SettingsCubit>.value(value: settingsCubit),
                  BlocProvider<VaultCubit>.value(value: vaultCubit),
                  BlocProvider<BackupCubit>.value(value: backupCubit),
                ],
                child: MaterialApp(
                  theme: AppTheme.lightTheme,
                  localizationsDelegates: locContext.localizationDelegates,
                  supportedLocales: locContext.supportedLocales,
                  locale: locContext.locale,
                  home: child,
                ),
              ),
            );
          },
        ),
      );
    }

    Future<void> pumpAndAssertNoErrors(
      WidgetTester tester,
      Locale locale,
      String screenName,
      Widget page, {
      Future<void> Function(WidgetTester)? afterPump,
    }) async {
      final caughtErrors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        caughtErrors.add(details);
      };

      try {
        await tester.pumpWidget(
          wrapWithLocale(locale: locale, screenName: screenName, child: page),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        if (afterPump != null) {
          await afterPump(tester);
          await tester.pumpAndSettle();
        }

        final thrown = tester.takeException();
        expect(
          thrown,
          isNull,
          reason:
              'Uncaught exception on $screenName [${locale.languageCode}]: $thrown',
        );
        expect(
          caughtErrors,
          isEmpty,
          reason:
              'FlutterError / overflow on $screenName [${locale.languageCode}]: '
              '${caughtErrors.map((e) => e.exceptionAsString()).join('\n')}',
        );
      } finally {
        FlutterError.onError = oldHandler;
      }
    }

    for (final lang in AppLanguages.supportedLanguages) {
      testWidgets(
          'All screens render cleanly without overflow in ${lang.languageCode} (${lang.languageName})',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final locale = lang.locale;
        final enJson = json.decode(
          File('assets/translations/${lang.languageCode}.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        String expected(String key) => enJson[key] as String;

        // 1. MainShell + HomePage across all 4 tabs
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (context, state, navigationShell) =>
                  MainShell(navigationShell: navigationShell),
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(path: '/', builder: (ctx, state) => const HomePage()),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                        path: '/vault',
                        builder: (ctx, state) => const VaultPage()),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                        path: '/settings',
                        builder: (ctx, state) => const SettingsPage()),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        final shellErrors = <FlutterErrorDetails>[];
        final oldHandler = FlutterError.onError;
        FlutterError.onError = shellErrors.add;
        try {
          await tester.pumpWidget(
            EasyLocalization(
              key: ValueKey('easy_${locale.languageCode}'),
              supportedLocales: AppLanguages.supportedLocales,
              path: 'assets/translations',
              fallbackLocale: const Locale('en'),
              startLocale: locale,
              saveLocale: false,
              useOnlyLangCode: true,
              assetLoader:
                  _MemoryTranslationAssetLoader(preloadedTranslations),
              child: Builder(
                builder: (locContext) {
                  return MultiRepositoryProvider(
                    providers: [
                      RepositoryProvider<NotificationService>.value(
                          value: notifService),
                      RepositoryProvider<LocalFileStorage>.value(
                          value: fileStorage),
                      RepositoryProvider<MedicineRepository>.value(
                          value: medRepo),
                    ],
                    child: MultiBlocProvider(
                      providers: [
                        BlocProvider<ItemsCubit>.value(value: itemsCubit),
                        BlocProvider<MedicineCubit>.value(value: medCubit),
                        BlocProvider<CallCubit>.value(value: callCubit),
                        BlocProvider<SettingsCubit>.value(value: settingsCubit),
                        BlocProvider<VaultCubit>.value(value: vaultCubit),
                        BlocProvider<BackupCubit>.value(value: backupCubit),
                      ],
                      child: MaterialApp.router(
                        theme: AppTheme.lightTheme,
                        localizationsDelegates: locContext.localizationDelegates,
                        supportedLocales: locContext.supportedLocales,
                        locale: locContext.locale,
                        routerConfig: router,
                      ),
                    ),
                  );
                },
              ),
            ),
          );
          // Wait for EasyLocalization delegate async load cleanly
          await tester.pump();
          await tester.pumpAndSettle();
          if (shellErrors.isNotEmpty) {
            fail('MainShell/Home errors in ${lang.languageCode}: '
                '${shellErrors.map((e) => e.toString()).join('\n')}');
          }

          // Verify localized bottom nav labels
          expect(find.text(expected(AppStrings.navHome)), findsOneWidget);
          expect(find.text(expected(AppStrings.navVault)), findsOneWidget);
          expect(find.text(expected(AppStrings.navSettings)), findsOneWidget);

          // Tap through all 4 Home tabs
          for (final tabKey in [
            AppStrings.callAlert,
            AppStrings.docAlert,
            AppStrings.medicineCare,
            AppStrings.lifePocket,
          ]) {
            if (shellErrors.isNotEmpty) {
              fail('Shell errors before $tabKey in ${lang.languageCode}: '
                  '${shellErrors.map((e) => e.exceptionAsString()).join('\n')}');
            }
            await tester.tap(find.text(expected(tabKey)).first);
            await tester.pumpAndSettle();
          }

          // Visit Vault and Settings tabs via MainShell
          await tester.tap(find.text(expected(AppStrings.navVault)));
          await tester.pumpAndSettle();
          await tester.tap(find.text(expected(AppStrings.navSettings)));
          await tester.pumpAndSettle();
          expect(find.text(expected(AppStrings.language)), findsOneWidget);

          expect(tester.takeException(), isNull);
          expect(shellErrors, isEmpty,
              reason:
                  'MainShell/Home overflow in ${lang.languageCode}: '
                  '${shellErrors.map((e) => e.exceptionAsString()).join('\n')}');
        } finally {
          FlutterError.onError = oldHandler;
        }

        // 2. LanguagePage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'LanguagePage',
          const LanguagePage(),
        );

        // 3. SearchPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'SearchPage',
          const SearchPage(),
        );

        // 4. CategoriesHubPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'CategoriesHubPage',
          const CategoriesHubPage(),
        );

        // 5. LifePocketPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'LifePocketPage',
          const LifePocketPage(),
        );

        // 6. CallAlertPage, CallDetailPage & AddEditCallPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'CallAlertPage',
          const CallAlertPage(),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'CallDetailPage',
          CallDetailPage(call: sampleCall),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'AddEditCallPage',
          AddEditCallPage(existingCall: sampleCall),
        );

        // 7. DocAlertPage & DocDetailPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'DocAlertPage',
          const DocAlertPage(),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'DocDetailPage',
          DocDetailPage(item: sampleItems[2]),
        );

        // 8. BackupRestorePage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'BackupRestorePage',
          const BackupRestorePage(),
        );

        // 9. AddEditItemPage (Bill, Grocery, Document)
        for (final sub in [
          ItemSubcategory.bill,
          ItemSubcategory.grocery,
          ItemSubcategory.document,
        ]) {
          await pumpAndAssertNoErrors(
            tester,
            locale,
            'AddEditItemPage(${sub.code})',
            AddEditItemPage(initialSubcategory: sub),
          );
        }

        // 10. ItemDetailPage (Bill & Grocery) & RenewalFlowPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'ItemDetailPage(bill)',
          ItemDetailPage(item: sampleItems[0]),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'ItemDetailPage(grocery)',
          ItemDetailPage(item: sampleItems[1]),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'RenewalFlowPage',
          RenewalFlowPage(item: sampleItems[2]),
        );

        // 11. AddEditMedicinePage (edit existing with Alarm Mode enabled)
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'AddEditMedicinePage',
          AddEditMedicinePage(existingMedicine: sampleMedicine),
        );

        // 12. TodaySchedulePage (both Daily Doses & All Prescriptions tabs)
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'TodaySchedulePage',
          const TodaySchedulePage(),
          afterPump: (t) async {
            final allPresc = find.textContaining(
              expected(AppStrings.allPrescriptionsCount)
                  .replaceAll('{count}', '1'),
            );
            if (allPresc.evaluate().isNotEmpty) {
              await t.tap(allPresc.first);
            }
          },
        );

        // 13. MedicineHistoryPage & MedicineDetailPage
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'MedicineHistoryPage',
          MedicineHistoryPage(historyFuture: Future.value(sampleHistory)),
        );
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'MedicineDetailPage',
          MedicineDetailPage(
            medicine: sampleMedicine,
            dose: sampleHistory.first,
          ),
        );

        // 14. CaregiverContactsPage (+ Add dialog)
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'CaregiverContactsPage',
          const CaregiverContactsPage(),
          afterPump: (t) async {
            await t.tap(find.byIcon(Icons.person_add_rounded));
          },
        );

        // 15. FaqPage (scroll all categories & expand an FAQ item)
        await pumpAndAssertNoErrors(
          tester,
          locale,
          'FaqPage',
          const FaqPage(),
          afterPump: (t) async {
            expect(find.text(expected(AppStrings.faqHeroTitle)), findsOneWidget);
            expect(find.text(expected(AppStrings.lifePocket)), findsOneWidget);
            await t.scrollUntilVisible(
              find.text(expected(AppStrings.callAlert)),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            expect(find.text(expected(AppStrings.callAlert)), findsOneWidget);
            await t.scrollUntilVisible(
              find.byKey(const Key('faq_question_1')),
              250,
              scrollable: find.byType(Scrollable).first,
            );
            await t.ensureVisible(find.byKey(const Key('faq_question_1')));
            await t.pumpAndSettle();
            await t.tap(find.byKey(const Key('faq_question_1')));
          },
        );
      });
    }

    testWidgets(
        'Selecting a language in LanguagePage calls context.setLocale and updates rendered text live',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        EasyLocalization(
          key: const ValueKey('easy_live_switch'),
          supportedLocales: AppLanguages.supportedLocales,
          path: 'assets/translations',
          fallbackLocale: const Locale('en'),
          startLocale: const Locale('en'),
          saveLocale: false,
          useOnlyLangCode: true,
          assetLoader: _MemoryTranslationAssetLoader(preloadedTranslations),
          child: Builder(
            builder: (locContext) {
              return MultiRepositoryProvider(
                providers: [
                  RepositoryProvider<NotificationService>.value(
                      value: notifService),
                  RepositoryProvider<LocalFileStorage>.value(
                      value: fileStorage),
                ],
                child: MultiBlocProvider(
                  providers: [
                    BlocProvider<ItemsCubit>.value(value: itemsCubit),
                    BlocProvider<SettingsCubit>.value(value: settingsCubit),
                  ],
                  child: MaterialApp(
                    theme: AppTheme.lightTheme,
                    localizationsDelegates: locContext.localizationDelegates,
                    supportedLocales: locContext.supportedLocales,
                    locale: locContext.locale,
                    home: const LanguagePage(),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Select Language'), findsOneWidget);
      expect(find.text('Confirm Language'), findsOneWidget);

      // Select Telugu (తెలుగు)
      await tester.tap(find.text('తెలుగు'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_language_button')));
      await tester.pumpAndSettle();

      // Now AppBar and button update dynamically to Telugu!
      expect(find.text('భాషను ఎంచుకోండి'), findsOneWidget);
      expect(find.text('భాషను నిర్ధారించండి'), findsOneWidget);
    });

    test('MedicineVoiceService supports all 6 app languages', () {
      const voiceService = MedicineVoiceService();
      expect(MedicineVoiceLanguage.values.length, 6);
      for (final lang in AppLanguages.supportedLanguages) {
        final voiceLang = MedicineVoiceLanguage.fromLocale(lang.languageCode);
        expect(voiceLang.locale.startsWith(lang.languageCode), isTrue);
        final speech = voiceService.getReminderSpeechText(
          medicineName: 'Paracetamol',
          dosage: '500 mg',
          instruction: MealInstruction.afterFood,
          language: voiceLang,
        );
        expect(speech, contains('Paracetamol'));
        expect(speech, contains('500 mg'));
      }
    });
  });
}
