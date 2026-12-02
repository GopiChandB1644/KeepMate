import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/enums/item_enums.dart';
import '../../features/backup_restore/pages/backup_restore_page.dart';
import '../../features/categories/pages/categories_hub_page.dart';
import '../../features/doc_alert/pages/doc_alert_page.dart';
import '../../features/doc_alert/pages/doc_detail_page.dart';
import '../../features/document_vault/pages/vault_page.dart';
import '../../features/call_alert/domain/entities/call_reminder_entity.dart';
import '../../features/call_alert/presentation/add_edit_call_page.dart';
import '../../features/call_alert/presentation/call_alert_page.dart';
import '../../features/call_alert/presentation/call_detail_page.dart';
import '../../features/home/pages/home_page.dart';
import '../../features/life_pocket/pages/life_pocket_page.dart';
import '../../features/search/pages/search_page.dart';
import '../../features/settings/pages/faq_page.dart';
import '../../features/settings/pages/language_page.dart';
import '../../features/settings/pages/settings_page.dart';
import '../../features/splash/pages/splash_page.dart';
import '../../features/tracked_items/domain/entities/tracked_item_entity.dart';
import '../../features/tracked_items/pages/add_edit_item_page.dart';
import '../../features/tracked_items/pages/item_detail_page.dart';
import '../../features/tracked_items/pages/renewal_flow_page.dart';
import '../../features/medicine_care/presentation/add_edit_medicine_page.dart';
import '../../features/medicine_care/presentation/medicine_detail_page.dart';
import '../../features/medicine_care/presentation/today_schedule_page.dart';
import '../../features/medicine_care/presentation/medicine_history_page.dart';
import '../../features/medicine_care/presentation/caregiver_contacts_page.dart';
import '../../features/medicine_care/domain/entities/medicine_entity.dart';
import '../shell/main_shell.dart';
import 'app_routes.dart';

final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter createRouter({String initialLocation = AppRoutes.splash}) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SplashPage(),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: MainShell(navigationShell: navigationShell),
            transitionDuration: const Duration(milliseconds: 420),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                ),
                child: child,
              );
            },
          );
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // Branch 1: Vault
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.vault,
                builder: (context, state) => const VaultPage(),
              ),
            ],
          ),
          // Branch 2: Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),

      // Direct routes outside bottom nav
      GoRoute(
        path: AppRoutes.categories,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CategoriesHubPage(),
      ),
      GoRoute(
        path: AppRoutes.lifePocket,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LifePocketPage(),
      ),
      GoRoute(
        path: AppRoutes.callAlert,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CallAlertPage(),
      ),
      GoRoute(
        path: AppRoutes.callDetail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final call = state.extra as CallReminderEntity;
          return CallDetailPage(call: call);
        },
      ),
      GoRoute(
        path: AppRoutes.callAdd,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is CallReminderEntity) {
            return AddEditCallPage(existingCall: extra);
          } else if (extra is Map<String, dynamic>) {
            return AddEditCallPage(
              initialFrequency: extra['frequency'] as CallFrequency?,
              initialNotePreset: extra['note'] as String?,
            );
          }
          return const AddEditCallPage();
        },
      ),
      GoRoute(
        path: AppRoutes.docAlert,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DocAlertPage(),
      ),
      GoRoute(
        path: AppRoutes.docDetail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final item = state.extra as TrackedItemEntity;
          return DocDetailPage(item: item);
        },
      ),
      GoRoute(
        path: AppRoutes.backupRestore,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const BackupRestorePage(),
      ),
      GoRoute(
        path: AppRoutes.language,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LanguagePage(),
      ),
      GoRoute(
        path: AppRoutes.faq,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FaqPage(),
      ),
      GoRoute(
        path: AppRoutes.search,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SearchPage(),
      ),
      GoRoute(
        path: AppRoutes.addItem,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is TrackedItemEntity) {
            return AddEditItemPage(existingItem: extra);
          } else if (extra is ItemSubcategory) {
            return AddEditItemPage(initialSubcategory: extra);
          } else if (extra is Map<String, dynamic>) {
            return AddEditItemPage(
              initialSubcategory: extra['subcategory'] as ItemSubcategory?,
              initialTitle: extra['title'] as String?,
              initialStorageLocation:
                  extra['storageLocation'] as StorageLocation?,
              initialNoExpiry: extra['noExpiry'] as bool? ?? false,
            );
          }
          return const AddEditItemPage();
        },
      ),
      GoRoute(
        path: AppRoutes.itemDetail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final item = state.extra as TrackedItemEntity;
          return item.category == ItemCategory.docAlert
              ? DocDetailPage(item: item)
              : ItemDetailPage(item: item);
        },
      ),
      GoRoute(
        path: AppRoutes.renewal,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final item = state.extra as TrackedItemEntity;
          return RenewalFlowPage(item: item);
        },
      ),
      GoRoute(
        path: AppRoutes.medicineAdd,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          return AddEditMedicinePage(
            existingMedicine: extra is MedicineEntity ? extra : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.medicineDetail,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is MedicineDetailArgs) {
            return MedicineDetailPage(
              medicine: extra.medicine,
              dose: extra.dose,
            );
          }
          final med = extra as MedicineEntity;
          return MedicineDetailPage(medicine: med);
        },
      ),
      GoRoute(
        path: AppRoutes.medicineToday,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const TodaySchedulePage(),
      ),
      GoRoute(
        path: AppRoutes.medicineHistory,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MedicineHistoryPage(),
      ),
      GoRoute(
        path: AppRoutes.medicineFamily,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CaregiverContactsPage(),
      ),
    ],
  );
}
