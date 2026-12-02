import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../core/design_system/app_colors.dart';
import '../../../core/design_system/app_text.dart';
import '../../../core/enums/item_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/call_cubit.dart';
import '../domain/entities/call_reminder_entity.dart';

class AddEditCallPage extends StatefulWidget {
  final CallReminderEntity? existingCall;
  final CallFrequency? initialFrequency;
  final String? initialNotePreset;

  const AddEditCallPage({
    super.key,
    this.existingCall,
    this.initialFrequency,
    this.initialNotePreset,
  });

  @override
  State<AddEditCallPage> createState() => _AddEditCallPageState();
}

class _AddEditCallPageState extends State<AddEditCallPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late CallFrequency _frequency;
  late ReminderMode _reminderMode;
  TimeOfDay? _pickedTime;
  late DateTime _oneTimeDate;
  late List<int> _daysOfWeek;
  bool _vibrationEnabled = true;
  bool _isSaving = false;

  bool get _isEditing => widget.existingCall != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCall;
    if (existing != null) {
      _nameCtrl.text = existing.contactName;
      _phoneCtrl.text = existing.phoneNumber;
      _noteCtrl.text = existing.notes ?? '';
      _frequency = existing.frequency;
      _reminderMode = existing.reminderMode;
      final parts = existing.callTime.split(':');
      if (parts.length == 2) {
        _pickedTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 9,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
      _oneTimeDate = existing.scheduledDate != null
          ? (DateTime.tryParse(existing.scheduledDate!) ?? DateTime.now())
          : DateTime.now();
      _daysOfWeek = List<int>.from(existing.daysOfWeek);
      _vibrationEnabled = existing.vibrationEnabled;
    } else {
      _frequency = widget.initialFrequency ?? CallFrequency.daily;
      _reminderMode = ReminderMode.notification;
      _pickedTime = null; // User must pick explicit time (no fixed default)
      _oneTimeDate = DateTime.now();
      _daysOfWeek = [1, 2, 3, 4, 5, 6, 7];
      if (widget.initialNotePreset != null) {
        _noteCtrl.text = widget.initialNotePreset!;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCallTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _pickedTime ?? now,
    );
    if (picked != null && mounted) {
      setState(() => _pickedTime = picked);
    }
  }

  Future<void> _pickCallDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _oneTimeDate.isBefore(today) ? today : _oneTimeDate,
      firstDate: today,
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) {
      setState(() => _oneTimeDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_pickedTime == null) {
      showToast(
        context,
        AppStrings.selectCallTimeError.trSafe(),
        type: ToastType.error,
        icon: Icons.access_time_rounded,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final callTimeStr =
          '${_pickedTime!.hour.toString().padLeft(2, '0')}:${_pickedTime!.minute.toString().padLeft(2, '0')}';
      final scheduledDateStr = _frequency == CallFrequency.oneTime
          ? DateFormat('yyyy-MM-dd').format(_oneTimeDate)
          : null;
      final noteText = _noteCtrl.text.trim();

      final entity = CallReminderEntity(
        id: widget.existingCall?.id ?? const Uuid().v4(),
        contactName: _nameCtrl.text.trim(),
        phoneNumber: _phoneCtrl.text.trim(),
        notes: noteText.isEmpty ? null : noteText,
        callTime: callTimeStr,
        frequency: _frequency,
        scheduledDate: scheduledDateStr,
        daysOfWeek:
            _daysOfWeek.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : _daysOfWeek,
        reminderMode: _reminderMode,
        isActive: true,
        isCompleted: false,
        lastCalledAt: widget.existingCall?.lastCalledAt,
        snoozeDurationMinutes: widget.existingCall?.snoozeDurationMinutes ?? 5,
        maximumRingingDurationMinutes:
            widget.existingCall?.maximumRingingDurationMinutes ?? 10,
        vibrationEnabled: _vibrationEnabled,
        createdAt: widget.existingCall?.createdAt ?? nowIso,
        updatedAt: nowIso,
      );

      await context.read<CallCubit>().saveCallReminder(entity);
      if (mounted) {
        showToast(
          context,
          AppStrings.callSavedToast.trSafe(),
          type: ToastType.success,
          icon: Icons.check_circle_rounded,
        );
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existingCall;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.deleteCallTitle.trSafe()),
        content: Text(
          AppStrings.deleteCallConfirm.trSafe({
            'name': existing.contactName,
            'phone': existing.phoneNumber,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.cancel.trSafe()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.delete.trSafe()),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<CallCubit>().deleteCallReminder(existing.id);
      if (mounted) {
        showToast(
          context,
          AppStrings.callDeletedToast.trSafe(),
          type: ToastType.info,
          icon: Icons.delete_outline_rounded,
        );
        Navigator.of(context).pop(true);
      }
    }
  }

  String _formattedPickedTime() {
    if (_pickedTime == null) return AppStrings.pickCallTimePrompt.trSafe();
    final dt = DateTime(2026, 1, 1, _pickedTime!.hour, _pickedTime!.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  List<String> _weekdayShortLabels(BuildContext context) {
    final lang = EasyLocalization.of(context)?.locale.languageCode ?? 'en';
    // Jan 5, 2026 is a Monday -> 7 consecutive ISO weekdays Mon..Sun
    return List.generate(7, (i) {
      final date = DateTime(2026, 1, 5 + i);
      try {
        return DateFormat.E(lang).format(date);
      } catch (_) {
        return DateFormat.E('en').format(date);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final dayLabels = _weekdayShortLabels(context);

    return AppScaffold(
      category: ItemCategory.callAlert,
      appBar: AppBar(
        title: Text(
          _isEditing
              ? AppStrings.editCallAlert.trSafe()
              : AppStrings.addCallAlert.trSafe(),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.dangerRed),
              onPressed: _confirmDelete,
              tooltip: AppStrings.delete.trSafe(),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(
              AppStrings.callAlertSubtitle.trSafe(),
              style: AppText.bodyMedium.copyWith(
                color: context.textSecondaryColor,
              ),
            ),
            const SizedBox(height: 16),

            // Contact Name
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: AppStrings.contactNameReq.trSafe(),
                hintText: AppStrings.contactNameHint.trSafe(),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return AppStrings.enterContactNameError.trSafe();
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Phone Number
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: AppStrings.phoneNumberReq.trSafe(),
                hintText: AppStrings.phoneNumberHint.trSafe(),
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
              validator: (val) {
                final clean = val?.trim() ?? '';
                if (clean.length < 3 ||
                    !RegExp(r'[0-9+*#]').hasMatch(clean)) {
                  return AppStrings.enterPhoneNumberError.trSafe();
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Call Time Picker (User-selected)
            Text(
              AppStrings.callTimeReq.trSafe(),
              style: AppText.label.copyWith(
                fontSize: 14,
                color: context.textPrimaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickCallTime,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _pickedTime != null
                        ? AppColors.callAlertColor
                        : context.cardBorderColor,
                    width: _pickedTime != null ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.access_time_filled_rounded,
                      color: _pickedTime != null
                          ? AppColors.callAlertColor
                          : context.textMutedColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _formattedPickedTime(),
                        style: AppText.bodyLarge.copyWith(
                          color: _pickedTime != null
                              ? context.textPrimaryColor
                              : context.textSecondaryColor,
                          fontWeight: _pickedTime != null
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Frequency Toggle: Daily vs One-Time
            Text(
              AppStrings.callFrequency.trSafe(),
              style: AppText.label.copyWith(
                fontSize: 14,
                color: context.textPrimaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _SelectableOptionCard(
                    icon: Icons.repeat_rounded,
                    title: AppStrings.dailyCall.trSafe(),
                    subtitle: AppStrings.dailyCallDesc.trSafe(),
                    selected: _frequency == CallFrequency.daily,
                    color: AppColors.callAlertColor,
                    onTap: () =>
                        setState(() => _frequency = CallFrequency.daily),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SelectableOptionCard(
                    icon: Icons.event_rounded,
                    title: AppStrings.oneTimeCall.trSafe(),
                    subtitle: AppStrings.oneTimeCallDesc.trSafe(),
                    selected: _frequency == CallFrequency.oneTime,
                    color: AppColors.callAlertColor,
                    onTap: () =>
                        setState(() => _frequency = CallFrequency.oneTime),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (_frequency == CallFrequency.oneTime) ...[
              Text(
                AppStrings.callDateReq.trSafe(),
                style: AppText.label.copyWith(
                  fontSize: 14,
                  color: context.textPrimaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickCallDate,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.callAlertColor.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: AppColors.callAlertColor, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          DateFormat('EEE, dd MMM yyyy').format(_oneTimeDate),
                          style: AppText.bodyLarge.copyWith(
                            color: context.textPrimaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(7, (idx) {
                  final isoDay = idx + 1;
                  final selected = _daysOfWeek.contains(isoDay);
                  return FilterChip(
                    label: Text(dayLabels[idx]),
                    selected: selected,
                    selectedColor:
                        AppColors.callAlertColor.withValues(alpha: 0.18),
                    checkmarkColor: AppColors.callAlertColor,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          if (!_daysOfWeek.contains(isoDay)) {
                            _daysOfWeek.add(isoDay);
                            _daysOfWeek.sort();
                          }
                        } else if (_daysOfWeek.length > 1) {
                          _daysOfWeek.remove(isoDay);
                        }
                      });
                    },
                  );
                }),
              ),
              const SizedBox(height: 16),
            ],

            // Reminder Mode: Notification vs Alarm
            Text(
              AppStrings.reminderType.trSafe(),
              style: AppText.label.copyWith(
                fontSize: 14,
                color: context.textPrimaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _SelectableOptionCard(
                    icon: Icons.notifications_active_rounded,
                    title: AppStrings.modeNotification.trSafe(),
                    subtitle: AppStrings.normalAlertSound.trSafe(),
                    selected: _reminderMode == ReminderMode.notification,
                    color: AppColors.primary,
                    onTap: () => setState(
                        () => _reminderMode = ReminderMode.notification),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SelectableOptionCard(
                    icon: Icons.alarm_on_rounded,
                    title: AppStrings.modeAlarm.trSafe(),
                    subtitle: AppStrings.continuousRingFullScreen.trSafe(),
                    selected: _reminderMode == ReminderMode.alarm,
                    color: AppColors.dangerRed,
                    onTap: () =>
                        setState(() => _reminderMode = ReminderMode.alarm),
                  ),
                ),
              ],
            ),
            if (_reminderMode == ReminderMode.alarm) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.callAlertColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.callAlertColor.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.phone_in_talk_rounded,
                            color: AppColors.callAlertColor, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.callAlarmModeInfo.trSafe(),
                            style: AppText.bodySmall.copyWith(
                              color: context.textPrimaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.vibrateDuringAlarm.trSafe(),
                            style: AppText.bodyMedium.copyWith(
                              color: context.textPrimaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: _vibrationEnabled,
                          activeTrackColor: AppColors.callAlertColor,
                          onChanged: (v) =>
                              setState(() => _vibrationEnabled = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Optional Note
            TextFormField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: AppStrings.callNoteOptional.trSafe(),
                hintText: AppStrings.callNoteHint.trSafe(),
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.callAlertColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _isEditing
                    ? AppStrings.updateCallAlert.trSafe()
                    : AppStrings.saveCallAlert.trSafe(),
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SelectableOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : context.cardBorderColor,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: selected ? color : context.textSecondaryColor),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.label.copyWith(
                fontSize: 14,
                color: selected ? color : context.textPrimaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodySmall.copyWith(
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
