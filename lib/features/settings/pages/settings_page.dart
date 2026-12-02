import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/localization/app_languages.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/notifications/reminder_recovery_service.dart';
import '../../../../core/notifications/reminder_scheduler.dart';
import '../../../../core/utils/date_utils.dart';
import '../../medicine_care/cubit/medicine_cubit.dart';
import '../../medicine_care/data/repositories/medicine_repository_impl.dart';
import '../../medicine_care/services/medicine_notification_service.dart';
import '../../medicine_care/services/native_alarm_bridge.dart';
import '../../call_alert/cubit/call_cubit.dart';
import '../../call_alert/cubit/call_state.dart';
import '../../call_alert/data/repositories/call_reminder_repository_impl.dart';
import '../../call_alert/services/call_notification_service.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../tracked_items/cubit/items_cubit.dart';
import '../../tracked_items/cubit/items_state.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return AppStrings.themeSystem.trSafe();
      case ThemeMode.light:
        return AppStrings.themeLight.trSafe();
      case ThemeMode.dark:
        return AppStrings.themeDark.trSafe();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLangCode =
        EasyLocalization.of(context)?.locale.languageCode ??
        Localizations.maybeLocaleOf(context)?.languageCode ??
        'en';
    final currentLanguage = AppLanguages.byCode(currentLangCode);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: KeepRemindAppBar(
        title: AppStrings.settingsTitle.trSafe(),
        subtitle: AppStrings.settingsSubtitle.trSafe(),
        showBack: true,
      ),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final cubit = context.read<SettingsCubit>();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              // 1. App Identity Card (Calm, dignified brand header)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.cardBorderColor),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: AppColors.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  AppConstants.appName,
                                  style: AppText.h2.copyWith(fontSize: 19),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySubtle,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'v${AppConstants.appVersion}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppStrings.appTagline.trSafe(),
                            style: AppText.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. Status Banner ("Everything is Safe!" / "X Items Need Attention")
              Builder(
                builder: (context) {
                  ItemsState? itemsState;
                  try {
                    itemsState = context.watch<ItemsCubit>().state;
                  } catch (_) {
                    itemsState = null;
                  }

                  final urgent = itemsState?.urgentItems ?? const [];
                  final isSafe = urgent.isEmpty;
                  final attentionCount = (itemsState?.dueTodayCount ?? 0) +
                      (itemsState?.upcomingCount ?? 0) +
                      (itemsState?.expiredCount ?? 0);

                  final bannerBg = isSafe
                      ? AppColors.safeGreenSubtle
                      : AppColors.warningOrangeSubtle;
                  final bannerColor =
                      isSafe ? AppColors.safeGreen : AppColors.warningOrange;

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: bannerBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: bannerColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: bannerColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isSafe
                                ? Icons.check_circle_rounded
                                : Icons.priority_high_rounded,
                            color: bannerColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isSafe
                                    ? AppStrings.everythingSafe.trSafe()
                                    : AppStrings.itemsNeedAttention
                                        .trSafe({'count': '$attentionCount'}),
                                style: TextStyle(
                                  color: bannerColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isSafe
                                    ? AppStrings.noBillsExpiring.trSafe()
                                    : AppStrings.dueTodayOrNext7Days.trSafe(),
                                style: AppText.bodySmall.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              // 3. Storage Info Section
              Text(
                AppStrings.deviceStorage.trSafe(),
                style: AppText.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.cardBorderColor),
                ),
                child: Column(
                  children: [
                    _statRow(
                      Icons.description_outlined,
                      AppStrings.itemsTracked.trSafe(),
                      AppStrings.countRecords
                          .trSafe({'count': '${state.totalItemsCount}'}),
                    ),
                    const Divider(height: 16),
                    _statRow(
                      Icons.folder_open_outlined,
                      AppStrings.documentsStored.trSafe(),
                      AppStrings.countFiles
                          .trSafe({'count': '${state.totalDocumentsCount}'}),
                    ),
                    const Divider(height: 16),
                    _statRow(
                      Icons.storage_rounded,
                      AppStrings.storageUsed.trSafe(),
                      state.formattedStorageUsed,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.cleaning_services_rounded,
                            size: 16),
                        label: Text(
                          AppStrings.cleanDeletedCache.trSafe(),
                          textAlign: TextAlign.center,
                        ),
                        onPressed: () async {
                          final freed = await cubit.cleanOrphanedFiles();
                          if (context.mounted) {
                            final kb = (freed / 1024).toStringAsFixed(1);
                            showToast(
                              context,
                              freed > 0
                                  ? AppStrings.cleanedStorageToast
                                      .trSafe({'kb': kb})
                                  : AppStrings.storageOptimizedToast.trSafe(),
                              icon: Icons.check_circle_rounded,
                              type: ToastType.success,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 4. Preferences Section
              Text(
                AppStrings.preferences.trSafe(),
                style: AppText.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Material(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.cardBorderColor),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(
                          Icons.notifications_active_outlined,
                          color: AppColors.primary,
                        ),
                        title: Text(
                          AppStrings.expiryDueReminders.trSafe(),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          AppStrings.receiveAlertsDesc.trSafe(),
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: state.notificationsEnabled,
                        onChanged: (val) => cubit.toggleNotifications(val),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.access_time_rounded,
                            color: AppColors.warningOrange),
                        title: Text(
                          AppStrings.dailyAlertTime.trSafe(),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          AppStrings.notificationsArriveAt.trSafe({
                            'time': AppDateUtils.formatTime12Hour(
                                state.preferredReminderTime),
                          }),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final parts = state.preferredReminderTime.split(':');
                          final initH = parts.isNotEmpty
                              ? (int.tryParse(parts[0]) ?? 9)
                              : 9;
                          final initM = parts.length > 1
                              ? (int.tryParse(parts[1]) ?? 0)
                              : 0;
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(hour: initH, minute: initM),
                          );
                          if (picked != null) {
                            final h = picked.hour.toString().padLeft(2, '0');
                            final m = picked.minute.toString().padLeft(2, '0');
                            cubit.setReminderTime('$h:$m');
                          }
                        },
                      ),
                      // const Divider(height: 1),
                      // ListTile(
                      //   leading: const Icon(Icons.notifications_outlined,
                      //       color: AppColors.freshCheckColor),
                      //   title: Text(
                      //     AppStrings.sendTestAlert.trSafe(),
                      //     style: const TextStyle(
                      //         fontSize: 14, fontWeight: FontWeight.w600),
                      //   ),
                      //   subtitle: Text(
                      //     AppStrings.testAlertDesc.trSafe(),
                      //     style: const TextStyle(fontSize: 12),
                      //   ),
                      //   trailing: const Icon(Icons.send_rounded,
                      //       size: 18, color: AppColors.freshCheckColor),
                      //   onTap: () async {
                      //     final notif = context.read<NotificationService>();
                      //     await notif.showNotification(
                      //       id: 99999,
                      //       title: AppStrings.testNotifTitle.trSafe(),
                      //       body: AppStrings.testNotifBody.trSafe(),
                      //     );
                      //     if (context.mounted) {
                      //       showToast(
                      //         context,
                      //         AppStrings.testAlertSentToast.trSafe(),
                      //         icon: Icons.check_circle_rounded,
                      //         type: ToastType.success,
                      //       );
                      //     }
                      //   },
                      // ),
                      // const Divider(height: 1),
                      // ListTile(
                      //   leading: const Icon(Icons.alarm_outlined,
                      //       color: AppColors.medicineCareColor),
                      //   title: Text(
                      //     AppStrings.testAlarmMode.trSafe(),
                      //     style: const TextStyle(
                      //         fontSize: 14, fontWeight: FontWeight.w600),
                      //   ),
                      //   subtitle: Text(
                      //     AppStrings.testAlarmDesc.trSafe(),
                      //     style: const TextStyle(fontSize: 12),
                      //   ),
                      //   trailing: const Icon(Icons.play_circle_fill_rounded,
                      //       size: 20, color: AppColors.medicineCareColor),
                      //   onTap: () async {
                      //     final triggerTime =
                      //         DateTime.now().add(const Duration(seconds: 3));
                      //     final timeStr =
                      //         '${triggerTime.hour.toString().padLeft(2, '0')}:${triggerTime.minute.toString().padLeft(2, '0')}';
                      //     await NativeAlarmBridge().scheduleAlarm(
                      //       id: 999991,
                      //       medicineId: 'test-alarm-diag',
                      //       medicineName:
                      //           AppStrings.sampleMedicineParacetamol.trSafe(),
                      //       dosage: AppStrings.sampleDosage650mg.trSafe(),
                      //       mealInstruction: AppStrings.mealAfterFood.trSafe(),
                      //       doseTime: timeStr,
                      //       triggerDateTime: triggerTime,
                      //       snoozeMinutes: 5,
                      //       maxDurationMinutes: 10,
                      //       vibrationEnabled: true,
                      //       isOneShot: true,
                      //     );
                      //     if (context.mounted) {
                      //       showToast(
                      //         context,
                      //         AppStrings.testAlarmScheduledToast.trSafe(),
                      //         icon: Icons.alarm_on_rounded,
                      //         type: ToastType.success,
                      //       );
                      //     }
                      //   },
                      // ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.alarm_off_rounded,
                            color: AppColors.dangerRed),
                        title: Text(
                          AppStrings.clearAllAlarmsTitle.trSafe(),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          AppStrings.clearAllAlarmsDesc.trSafe(),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.cleaning_services_rounded,
                            size: 18, color: AppColors.dangerRed),
                        onTap: () async {
                          final notif = context.read<NotificationService>();
                          await NativeAlarmBridge().stopActiveAlarm();
                          await NativeAlarmBridge().cancelAllAlarms();
                          await notif.cancelAll();

                          if (!context.mounted) return;
                          try {
                            final db = context.read<AppDatabase>();
                            await ReminderRecoveryService(
                              database: db,
                              scheduler:
                                  ReminderScheduler(notificationService: notif),
                            ).reconcileAll();
                            final medRepo = MedicineRepositoryImpl(db: db);
                            final allMeds = await medRepo.getAllMedicines();
                            await MedicineNotificationService(
                              notificationService: notif,
                            ).reconcileMedicines(allMeds);

                            final callRepo = CallReminderRepositoryImpl(db: db);
                            final allCalls = await callRepo.getAllCallReminders();
                            await CallNotificationService(
                              notificationService: notif,
                            ).reconcileCallReminders(allCalls);
                          } catch (_) {
                            try {
                              if (!context.mounted) return;
                              final medCubit = context.read<MedicineCubit>();
                              final callCubit = context.read<CallCubit>();
                              final medNotif = MedicineNotificationService(
                                notificationService: notif,
                              );
                              await medNotif.reconcileMedicines(
                                  medCubit.state.medicines);

                              final callState = callCubit.state;
                              if (callState is CallLoaded) {
                                await CallNotificationService(
                                  notificationService: notif,
                                ).reconcileCallReminders(callState.calls);
                              }
                            } catch (_) {}
                          }

                          if (context.mounted) {
                            showToast(
                              context,
                              AppStrings.allBackgroundAlarmsClearedToast
                                  .trSafe(),
                              icon: Icons.check_circle_rounded,
                              type: ToastType.success,
                            );
                          }
                        },
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.translate_rounded,
                            color: AppColors.primary),
                        title: Text(
                          AppStrings.language.trSafe(),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          currentLanguage.languageName,
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppRoutes.language),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.dark_mode_outlined,
                            color: AppColors.vaultColor),
                        title: Text(
                          AppStrings.appearanceTheme.trSafe(),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          _themeLabel(state.themeMode),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: DropdownButton<ThemeMode>(
                          value: state.themeMode,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(
                              value: ThemeMode.system,
                              child: Text(AppStrings.themeSystem.trSafe()),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.light,
                              child: Text(AppStrings.themeLight.trSafe()),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.dark,
                              child: Text(AppStrings.themeDark.trSafe()),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) cubit.setThemeMode(val);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 5. Data Security & Backup Section
              Text(
                AppStrings.securityAndBackups.trSafe(),
                style: AppText.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Material(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.cardBorderColor),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.lock_reset_rounded,
                        color: AppColors.safeGreen),
                    title: Text(
                      AppStrings.backupRestoreKmb.trSafe(),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      state.lastBackupDate != null
                          ? AppStrings.lastBackupDate.trSafe({
                              'date': AppDateUtils.formatDisplay(
                                DateTime.tryParse(state.lastBackupDate!),
                              ),
                            })
                          : AppStrings.noBackupYet.trSafe(),
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.backupRestore),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 6. Help & FAQ Section
              Text(
                AppStrings.helpAndFaqSection.trSafe(),
                style: AppText.h3.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Material(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.cardBorderColor),
                  ),
                  child: ListTile(
                    key: const Key('settings_faq_tile'),
                    leading: const Icon(
                      Icons.help_outline_rounded,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      AppStrings.faqTitle.trSafe(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      AppStrings.faqSubtitle.trSafe(),
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.faq),
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  Widget _statRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppText.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.h3.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
