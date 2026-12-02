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
import '../cubit/call_cubit.dart';
import '../cubit/call_state.dart';
import '../domain/entities/call_reminder_entity.dart';
import 'widgets/call_reminder_card.dart';

/// Dedicated detail view for a CallAlert reminder (active, paused, or completed).
class CallDetailPage extends StatelessWidget {
  final CallReminderEntity call;

  const CallDetailPage({super.key, required this.call});

  CallReminderEntity _resolveLiveCall(BuildContext context) {
    try {
      final state = context.watch<CallCubit>().state;
      if (state is CallLoaded) {
        for (final item in state.calls) {
          if (item.id == call.id) return item;
        }
      }
    } catch (_) {}
    return call;
  }

  String _formatTime(String hhMm) {
    final parts = hhMm.split(':');
    if (parts.length != 2) return hhMm;
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    return DateFormat('hh:mm a').format(DateTime(2026, 1, 1, hour, minute));
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return AppStrings.noDateSet.trSafe();
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy').format(parsed.toLocal());
  }

  String _formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return AppStrings.notCalledYet.trSafe();
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy • hh:mm a').format(parsed.toLocal());
  }

  Future<void> _confirmDelete(
      BuildContext context, CallReminderEntity liveCall) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.deleteCallTitle.trSafe()),
        content: Text(
          AppStrings.deleteCallConfirm.trSafe({
            'name': liveCall.contactName,
            'phone': liveCall.phoneNumber,
          }),
          style: AppText.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.cancel.trSafe()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              AppStrings.delete.trSafe(),
              style: const TextStyle(color: AppColors.dangerRed),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<CallCubit>().deleteCallReminder(liveCall.id);
      if (context.mounted) {
        showToast(
          context,
          AppStrings.callDeletedToast.trSafe(),
          icon: Icons.delete_sweep_rounded,
          type: ToastType.info,
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveCall = _resolveLiveCall(context);
    final isPaused = !liveCall.isActive && !liveCall.isCompleted;
    final statusLabel = liveCall.isCompleted
        ? AppStrings.completedBadge.trSafe()
        : isPaused
            ? AppStrings.callAlertPaused.trSafe()
            : liveCall.isCalledToday
                ? AppStrings.calledBadge.trSafe()
                : AppStrings.scheduledStatusLabel.trSafe();
    final statusColor = liveCall.isCompleted
        ? AppColors.safeGreen
        : isPaused
            ? context.textSecondaryColor
            : AppColors.callAlertColor;

    return AppScaffold(
      category: ItemCategory.callAlert,
      appBar: KeepRemindAppBar(
        title: AppStrings.callDetailsTitle.trSafe(),
        subtitle: AppStrings.callDetailsSub.trSafe(),
        showBack: true,
        actions: [
          CircleIconButton(
            icon: Icons.edit_outlined,
            size: 38,
            tooltip: AppStrings.editDetails.trSafe(),
            onTap: () => context.push(AppRoutes.callAdd, extra: liveCall),
          ),
          const SizedBox(width: 8),
          CircleIconButton(
            icon: Icons.delete_outline_rounded,
            size: 38,
            iconColor: AppColors.dangerRed,
            tooltip: AppStrings.delete.trSafe(),
            onTap: () => _confirmDelete(context, liveCall),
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
                        color: AppColors.callAlertColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        liveCall.reminderMode == ReminderMode.alarm
                            ? Icons.phone_callback_rounded
                            : Icons.call_rounded,
                        color: liveCall.isCompleted || isPaused
                            ? context.textMutedColor
                            : AppColors.callAlertColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.callAlert.trSafe().toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.callAlertColor,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            liveCall.contactName,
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
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      color: AppColors.callAlertColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.phoneNumberLabel.trSafe(),
                            style: AppText.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            liveCall.phoneNumber,
                            style: AppText.h3.copyWith(
                              color: context.textPrimaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.callAlertColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _formatTime(liveCall.callTime),
                        style: const TextStyle(
                          color: AppColors.callAlertColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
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
              children: [
                DetailInfoRow(
                  label: AppStrings.callFrequency.trSafe(),
                  value: liveCall.frequency.localizedLabel,
                ),
                if (liveCall.isOneTime)
                  DetailInfoRow(
                    label: AppStrings.callTimeLabel.trSafe(),
                    value:
                        '${_formatDate(liveCall.scheduledDate)} • ${_formatTime(liveCall.callTime)}',
                  )
                else
                  DetailInfoRow(
                    label: AppStrings.callTimeLabel.trSafe(),
                    value: _formatTime(liveCall.callTime),
                  ),
                DetailInfoRow(
                  label: AppStrings.reminderModeLabel.trSafe(),
                  value: liveCall.reminderMode == ReminderMode.alarm
                      ? AppStrings.modeAlarm.trSafe()
                      : AppStrings.modeNotification.trSafe(),
                ),
                DetailInfoRow(
                  label: AppStrings.lastCalledLabel.trSafe(),
                  value: _formatDateTime(liveCall.lastCalledAt),
                ),
                if (liveCall.notes != null &&
                    liveCall.notes!.trim().isNotEmpty)
                  DetailInfoRow(
                    label: AppStrings.notesLabel.trSafe(),
                    value: liveCall.notes!.trim(),
                  ),
              ],
            ),
          ),

          // Action buttons ONLY shown while reminder is not completed
          if (!liveCall.isCompleted) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => triggerDialpadWithFeedback(
                      context,
                      () => context
                          .read<CallCubit>()
                          .openDialpadForCall(liveCall),
                      liveCall.phoneNumber,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.callAlertColor,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 19),
                    label: Text(
                      AppStrings.callNow.trSafe(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        context.read<CallCubit>().markCalled(liveCall.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.safeGreen,
                      side: BorderSide(
                        color: AppColors.safeGreen.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(
                      AppStrings.markCalled.trSafe(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => context
                  .read<CallCubit>()
                  .toggleActiveStatus(liveCall.id, !liveCall.isActive),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                liveCall.isActive
                    ? Icons.pause_circle_outline_rounded
                    : Icons.play_circle_outline_rounded,
              ),
              label: Text(
                liveCall.isDaily
                    ? (liveCall.isActive
                        ? AppStrings.stopCallReminder.trSafe()
                        : AppStrings.resumeCallReminder.trSafe())
                    : (liveCall.isActive
                        ? AppStrings.stopOneTimeCall.trSafe()
                        : AppStrings.resumeOneTimeCall.trSafe()),
              ),
            ),
          ],

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
