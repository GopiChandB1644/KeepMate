import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_constants.dart';
import '../core/database/app_database.dart';
import '../core/design_system/app_colors.dart';
import '../core/design_system/app_theme.dart';
import '../core/localization/app_languages.dart';
import '../core/localization/app_strings.dart';
import '../core/notifications/notification_service.dart';
import '../core/services/lost_data_service.dart';
import '../features/medicine_care/cubit/medicine_cubit.dart';
import '../features/medicine_care/data/repositories/medicine_repository_impl.dart';
import '../features/medicine_care/services/medicine_notification_service.dart';
import '../features/medicine_care/services/native_alarm_bridge.dart';
import '../features/call_alert/cubit/call_cubit.dart';
import '../features/call_alert/data/repositories/call_reminder_repository_impl.dart';
import '../features/call_alert/services/call_notification_service.dart';
import '../features/settings/cubit/settings_cubit.dart';
import '../features/settings/cubit/settings_state.dart';
import '../shared/widgets/app_toast.dart';
import '../state_injector.dart';
import 'router/app_router.dart';

class KeepRemindApp extends StatefulWidget {
  final AppDatabase database;
  final NotificationService notificationService;
  final GoRouter? router;

  const KeepRemindApp({
    super.key,
    required this.database,
    required this.notificationService,
    this.router,
  });

  @override
  State<KeepRemindApp> createState() => _KeepRemindAppState();
}

class _KeepRemindAppState extends State<KeepRemindApp>
    with WidgetsBindingObserver {
  late final GoRouter _router = widget.router ?? createRouter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkRecoveredMedia();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_reconcileMedicineStateOnResume());
    }
  }

  Future<void> _reconcileMedicineStateOnResume() async {
    try {
      final repo = MedicineRepositoryImpl(db: widget.database);
      final notifService = MedicineNotificationService(
        notificationService: widget.notificationService,
      );
      final allMeds = await repo.getAllMedicines();
      await notifService.reconcileMedicines(allMeds);

      final callRepo = CallReminderRepositoryImpl(db: widget.database);
      final callNotif = CallNotificationService(
        notificationService: widget.notificationService,
      );
      final allCalls = await callRepo.getAllCallReminders();
      await callNotif.reconcileCallReminders(allCalls);

      final navContext = rootNavigatorKey.currentContext;
      if (navContext != null && navContext.mounted) {
        final medCubit = navContext.read<MedicineCubit>();
        final callCubit = navContext.read<CallCubit>();
        try {
          await medCubit.syncPendingNativeActions();
        } catch (_) {}
        try {
          await callCubit.loadCalls();
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _checkRecoveredMedia() async {
    final file = await LostDataService.instance.checkAndRecoverLostData();
    if (file != null && mounted) {
      final navContext = rootNavigatorKey.currentContext;
      if (navContext != null && navContext.mounted) {
        showToast(
          navContext,
          AppStrings.cameraPhotoRecoveredToast.trSafe(),
          type: ToastType.success,
          icon: Icons.check_circle_rounded,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: AppStateInjector.repositoryProviders(
        database: widget.database,
        notificationService: widget.notificationService,
      ),
      child: MultiBlocProvider(
        providers: AppStateInjector.blocProviders,
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, settingsState) {
            AppColors.updateTheme(settingsState.themeMode);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.systemOverlayStyle(AppColors.isDark),
              child: Builder(
                builder: (locContext) {
                  final hasEasyLoc = EasyLocalization.of(locContext) != null;
                  if (hasEasyLoc) {
                    // Keep native Android alarm strings & notification channels in sync
                    NativeAlarmBridge().syncAlarmStrings();
                    widget.notificationService.syncAndroidChannelsLocale();
                  }
                  return MaterialApp.router(
                    title: AppConstants.appName,
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    darkTheme: AppTheme.darkTheme,
                    themeMode: settingsState.themeMode,
                    localizationsDelegates:
                        hasEasyLoc ? locContext.localizationDelegates : null,
                    supportedLocales: hasEasyLoc
                        ? locContext.supportedLocales
                        : AppLanguages.supportedLocales,
                    locale: hasEasyLoc ? locContext.locale : null,
                    routerConfig: _router,
                    builder: (context, child) {
                      final isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      AppColors.isDark = isDark;
                      return child ?? const SizedBox.shrink();
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Backward compatibility alias
typedef KeepMateApp = KeepRemindApp;
