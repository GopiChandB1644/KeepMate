import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../domain/entities/call_reminder_entity.dart';

class CallReminderCard extends StatelessWidget {
  final CallReminderEntity call;
  final VoidCallback onTap;
  final VoidCallback onCallTap;
  final VoidCallback onMarkCalled;
  final VoidCallback onToggleActive;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const CallReminderCard({
    super.key,
    required this.call,
    required this.onTap,
    required this.onCallTap,
    required this.onMarkCalled,
    required this.onToggleActive,
    required this.onEdit,
    required this.onDelete,
  });

  String _formatTime(String hhMm) {
    final parts = hhMm.split(':');
    if (parts.length != 2) return hhMm;
    final hour = int.tryParse(parts[0]) ?? 9;
    final minute = int.tryParse(parts[1]) ?? 0;
    final dt = DateTime(2026, 1, 1, hour, minute);
    return DateFormat('hh:mm a').format(dt);
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final isPaused = !call.isActive && !call.isCompleted;
    final statusBadge = call.isCompleted
        ? AppStrings.completedBadge.trSafe()
        : (call.isCalledToday ? AppStrings.calledBadge.trSafe() : null);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: call.isCompleted || isPaused
              ? context.cardBorderColor
              : AppColors.callAlertColor.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.callAlertColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.callAlertColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      call.reminderMode == ReminderMode.alarm
                          ? Icons.phone_callback_rounded
                          : Icons.call_rounded,
                      color: isPaused || call.isCompleted
                          ? context.textMutedColor
                          : AppColors.callAlertColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                call.contactName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.h3.copyWith(
                                  color: context.textPrimaryColor,
                                  decoration: call.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.callAlertColor
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _formatTime(call.callTime),
                                style: AppText.label.copyWith(
                                  fontSize: 12,
                                  color: AppColors.callAlertColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          call.phoneNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyMedium.copyWith(
                            color: context.textSecondaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (call.notes != null &&
                            call.notes!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            call.notes!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodySmall.copyWith(
                              color: context.textSecondaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded,
                        color: context.textSecondaryColor),
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onEdit();
                          break;
                        case 'toggle':
                          onToggleActive();
                          break;
                        case 'delete':
                          onDelete();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18),
                            const SizedBox(width: 8),
                            Text(AppStrings.edit.trSafe()),
                          ],
                        ),
                      ),
                      if (!call.isCompleted)
                        PopupMenuItem(
                          value: 'toggle',
                          child: Row(
                            children: [
                              Icon(
                                call.isActive
                                    ? Icons.pause_circle_outline_rounded
                                    : Icons.play_circle_outline_rounded,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                call.isDaily
                                    ? (call.isActive
                                        ? AppStrings.stopCallReminder.trSafe()
                                        : AppStrings.resumeCallReminder
                                            .trSafe())
                                    : (call.isActive
                                        ? AppStrings.stopOneTimeCall.trSafe()
                                        : AppStrings.resumeOneTimeCall.trSafe()),
                              ),
                            ],
                          ),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline_rounded,
                                size: 18, color: AppColors.dangerRed),
                            const SizedBox(width: 8),
                            Text(
                              AppStrings.delete.trSafe(),
                              style:
                                  const TextStyle(color: AppColors.dangerRed),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _BadgePill(
                    icon: call.isDaily
                        ? Icons.repeat_rounded
                        : Icons.event_rounded,
                    label: call.isDaily
                        ? AppStrings.dailyCall.trSafe()
                        : '${AppStrings.oneTimeCall.trSafe()}${call.scheduledDate != null ? ' • ${_formatDate(call.scheduledDate)}' : ''}',
                    color: AppColors.callAlertColor,
                  ),
                  _BadgePill(
                    icon: call.reminderMode == ReminderMode.alarm
                        ? Icons.alarm_on_rounded
                        : Icons.notifications_active_outlined,
                    label: call.reminderMode == ReminderMode.alarm
                        ? AppStrings.modeAlarm.trSafe()
                        : AppStrings.modeNotification.trSafe(),
                    color: call.reminderMode == ReminderMode.alarm
                        ? AppColors.dangerRed
                        : AppColors.primary,
                  ),
                  if (isPaused)
                    _BadgePill(
                      icon: Icons.pause_rounded,
                      label: AppStrings.callAlertPaused.trSafe(),
                      color: context.textSecondaryColor,
                    ),
                  if (statusBadge != null)
                    _BadgePill(
                      icon: Icons.check_circle_rounded,
                      label: statusBadge,
                      color: AppColors.safeGreen,
                    ),
                ],
              ),
              if (!call.isCompleted) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onCallTap,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.callAlertColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.call_rounded, size: 18),
                        label: Text(
                          AppStrings.callNow.trSafe(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: OutlinedButton.icon(
                        onPressed: onMarkCalled,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.safeGreen,
                          minimumSize: const Size(0, 44),
                          side: BorderSide(
                            color: AppColors.safeGreen.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 17),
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _BadgePill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label.copyWith(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> triggerDialpadWithFeedback(
  BuildContext context,
  Future<bool> Function() dialAction,
  String phoneNumber,
) async {
  final opened = await dialAction();
  if (!opened && context.mounted) {
    showToast(
      context,
      AppStrings.dialpadOpenError.trSafe({'phone': phoneNumber}),
      type: ToastType.error,
      icon: Icons.error_outline_rounded,
    );
  }
}
