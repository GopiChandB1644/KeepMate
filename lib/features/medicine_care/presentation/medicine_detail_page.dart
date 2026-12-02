import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/router/app_routes.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_text.dart';
import '../../../core/enums/item_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/detail_components.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/medicine_cubit.dart';
import '../cubit/medicine_state.dart';
import '../domain/entities/dose_log_entity.dart';
import '../domain/entities/medicine_entity.dart';

class MedicineDetailArgs {
  final MedicineEntity medicine;
  final DoseLogEntity? dose;

  const MedicineDetailArgs({
    required this.medicine,
    this.dose,
  });
}

/// Dedicated detail view for MedicineCare prescriptions and dose events.
class MedicineDetailPage extends StatelessWidget {
  final MedicineEntity medicine;
  final DoseLogEntity? dose;

  const MedicineDetailPage({
    super.key,
    required this.medicine,
    this.dose,
  });

  MedicineEntity _resolveLiveMedicine(MedicineState? state) {
    if (state != null) {
      for (final m in state.medicines) {
        if (m.id == medicine.id) return m;
      }
    }
    return medicine;
  }

  DoseLogEntity? _resolveLiveDose(MedicineState? state) {
    if (dose == null) return null;
    if (state != null) {
      for (final d in state.todayDoses) {
        if (d.medicine.id == dose!.medicine.id &&
            d.scheduledDate == dose!.scheduledDate &&
            d.scheduledTime == dose!.scheduledTime) {
          return d;
        }
      }
    }
    return dose;
  }

  String _formatTime(String hhmm) {
    try {
      final parts = hhmm.split(':');
      final dt =
          DateTime(2026, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
      return DateFormat('hh:mm a').format(dt);
    } catch (_) {
      return hhmm;
    }
  }

  String _localizedDoseLabel(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    switch (raw) {
      case 'Morning':
        return AppStrings.timeOfDayMorning.trSafe();
      case 'Afternoon':
        return AppStrings.timeOfDayAfternoon.trSafe();
      case 'Evening':
        return AppStrings.timeOfDayEvening.trSafe();
      case 'Night':
        return AppStrings.timeOfDayNight.trSafe();
      default:
        if (raw.startsWith('Dose ')) {
          return AppStrings.doseNumberLabel
              .trSafe({'number': raw.substring(5).trim()});
        }
        return raw;
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, MedicineEntity liveMedicine) async {
    final cubit = context.read<MedicineCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.deleteMedicineTitle.trSafe()),
        content: Text(
          AppStrings.deleteMedicineConfirm.trSafe({'name': liveMedicine.name}),
          style: AppText.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.keepMedicine.trSafe()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppStrings.deleteMedicine.trSafe()),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await cubit.deleteMedicine(liveMedicine.id);
      if (context.mounted) {
        showToast(
          context,
          AppStrings.medicineDeletedToast.trSafe({'name': liveMedicine.name}),
          type: ToastType.info,
          icon: Icons.delete_rounded,
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    MedicineState? medState;
    try {
      medState = context.watch<MedicineCubit>().state;
    } catch (_) {}

    final liveMedicine = _resolveLiveMedicine(medState);
    final liveDose = _resolveLiveDose(medState);

    final Color statusColor;
    final String statusLabel;
    if (liveDose != null) {
      switch (liveDose.status) {
        case DoseStatus.taken:
          statusColor = AppColors.safeGreen;
          statusLabel = AppStrings.taken.trSafe();
          break;
        case DoseStatus.skipped:
          statusColor = AppColors.textMuted;
          statusLabel = AppStrings.skipped.trSafe();
          break;
        case DoseStatus.snoozed:
          statusColor = AppColors.accent;
          statusLabel = AppStrings.snoozed.trSafe();
          break;
        case DoseStatus.missed:
        case DoseStatus.unconfirmed:
          statusColor = AppColors.dangerRed;
          statusLabel = AppStrings.unconfirmed.trSafe();
          break;
        case DoseStatus.pending:
          statusColor = AppColors.primary;
          statusLabel = AppStrings.upcoming.trSafe();
          break;
      }
    } else if (!liveMedicine.isActive) {
      statusColor = AppColors.warningOrange;
      statusLabel = AppStrings.pausedStopped.trSafe();
    } else {
      statusColor = AppColors.safeGreen;
      statusLabel = AppStrings.active.trSafe();
    }

    final bool showDoseActionButtons =
        liveDose != null && liveDose.isPending && liveMedicine.isActive;

    return AppScaffold(
      category: ItemCategory.medicineCare,
      appBar: KeepRemindAppBar(
        title: AppStrings.medicineDetailsTitle.trSafe(),
        subtitle: AppStrings.medicineDetailsSub.trSafe(),
        showBack: true,
        actions: [
          CircleIconButton(
            icon: Icons.edit_outlined,
            size: 38,
            tooltip: AppStrings.editSchedule.trSafe(),
            onTap: () =>
                context.push(AppRoutes.medicineAdd, extra: liveMedicine),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.delete_outline_rounded,
            size: 38,
            iconColor: AppColors.dangerRed,
            tooltip: AppStrings.deleteMedicine.trSafe(),
            onTap: () => _confirmDelete(context, liveMedicine),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.cardBorderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color:
                            AppColors.medicineCareColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          liveMedicine.medicineType.icon,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            liveMedicine.medicineType.localizedLabel
                                .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.medicineCareColor,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            liveMedicine.name,
                            style: AppText.h2.copyWith(
                              color: context.textPrimaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${liveMedicine.dosage} • ${liveMedicine.instructions.localizedLabel}',
                  style: AppText.bodyLarge.copyWith(
                    color: context.textSecondaryColor,
                  ),
                ),
                if (liveDose != null) ...[
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.alarm_rounded,
                        color: AppColors.medicineCareColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${liveDose.scheduledDate} • ${_formatTime(liveDose.scheduledTime)}',
                          style: AppText.h3.copyWith(
                            color: context.textPrimaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (liveDose.isTaken && liveDose.actionTime != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.confirmedAt.trSafe({
                        'time': DateFormat('hh:mm a')
                            .format(DateTime.parse(liveDose.actionTime!)),
                      }),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.safeGreen,
                      ),
                    ),
                  ] else if (liveDose.isSkipped &&
                      liveDose.skipReason != null &&
                      liveDose.skipReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.reasonPrefix
                          .trSafe({'reason': liveDose.skipReason!}),
                      style: TextStyle(
                        fontSize: 13,
                        color: context.textSecondaryColor,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(AppStrings.detailsLabel.trSafe(), style: AppText.label),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.cardBorderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (liveMedicine.doctorName != null &&
                    liveMedicine.doctorName!.trim().isNotEmpty)
                  DetailInfoRow(
                    label: AppStrings.prescribedByDoctor.trSafe(),
                    value: 'Dr. ${liveMedicine.doctorName!.trim()}',
                  ),
                DetailInfoRow(
                  label: AppStrings.startDate.trSafe(),
                  value: liveMedicine.startDate,
                ),
                DetailInfoRow(
                  label: AppStrings.endDateOptional.trSafe(),
                  value: liveMedicine.endDate ?? AppStrings.ongoing.trSafe(),
                ),
                DetailInfoRow(
                  label: AppStrings.reminderModeLabel.trSafe(),
                  value: liveMedicine.reminderMode == MedicineReminderMode.alarm
                      ? AppStrings.persistentAlarm.trSafe()
                      : AppStrings.modeNotification.trSafe(),
                ),
                if (liveMedicine.notes != null &&
                    liveMedicine.notes!.trim().isNotEmpty)
                  DetailInfoRow(
                    label: AppStrings.notesLabel.trSafe(),
                    value: liveMedicine.notes!.trim(),
                  ),
                if (liveMedicine.schedules.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.timingsLabel.trSafe(),
                    style: AppText.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.textSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: liveMedicine.schedules.map((s) {
                      final label = _localizedDoseLabel(s.doseLabel);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.medicineCareColor
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          label.isNotEmpty
                              ? '${_formatTime(s.doseTime)} ($label)'
                              : _formatTime(s.doseTime),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.medicineCareColor,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),

          // Action buttons ONLY when opened with an active pending dose
          if (showDoseActionButtons) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.safeGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_circle_rounded, size: 19),
                    label: Text(
                      AppStrings.markTaken.trSafe(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onPressed: () async {
                      await context.read<MedicineCubit>().markDoseTaken(liveDose);
                      if (context.mounted) {
                        showToast(
                          context,
                          AppStrings.markedTakenToast
                              .trSafe({'name': liveMedicine.name}),
                          type: ToastType.success,
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.snooze_rounded, size: 18),
                    label: Text(
                      AppStrings.snooze.trSafe(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () async {
                      await context
                          .read<MedicineCubit>()
                          .snoozeDose(liveDose, minutes: 15);
                      if (context.mounted) {
                        showToast(
                          context,
                          AppStrings.snoozed15Toast.trSafe(),
                          type: ToastType.info,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(AppStrings.skipDose.trSafe()),
              onPressed: () async {
                await context.read<MedicineCubit>().markDoseSkipped(liveDose);
                if (context.mounted) {
                  showToast(
                    context,
                    AppStrings.doseMarkedSkippedToast.trSafe(),
                    type: ToastType.info,
                  );
                }
              },
            ),
          ],

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
