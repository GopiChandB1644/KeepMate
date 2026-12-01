import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/widgets.dart';
import '../cubit/backup_cubit.dart';
import '../cubit/backup_state.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _showCreateBackupDialog() {
    _passwordController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.protectBackupTitle.trSafe()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.protectBackupDesc.trSafe()),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                hintText: AppStrings.enterSecretPassword.trSafe(),
                prefixIcon: const Icon(Icons.lock_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppStrings.cancel.trSafe()),
          ),
          ElevatedButton(
            onPressed: () {
              final pwd = _passwordController.text.trim();
              if (pwd.length < 4) {
                showToast(
                  context,
                  AppStrings.passwordMinChars.trSafe(),
                  icon: Icons.lock_outline_rounded,
                  type: ToastType.warning,
                );
                return;
              }
              Navigator.pop(ctx);
              context.read<BackupCubit>().createBackup(password: pwd);
            },
            child: Text(AppStrings.createKmbBackup.trSafe()),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndRestore() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );

    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);

    if (!mounted) return;

    _passwordController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.unlockBackupTitle.trSafe()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.enterPasswordForFile
                  .trSafe({'filename': file.uri.pathSegments.last}),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(
                hintText: AppStrings.backupPasswordHint.trSafe(),
                prefixIcon: const Icon(Icons.lock_open_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppStrings.cancel.trSafe()),
          ),
          ElevatedButton(
            onPressed: () {
              final pwd = _passwordController.text.trim();
              Navigator.pop(ctx);
              context
                  .read<BackupCubit>()
                  .inspectBackupFile(file: file, password: pwd);
            },
            child: Text(AppStrings.inspectVerify.trSafe()),
          ),
        ],
      ),
    );
  }

  void _showRestorePreviewDialog(BackupState state) {
    final preview = state.preview!;
    final manifest = preview.manifest;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.restoreConfirmTitle.trSafe()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.restoreConfirmDesc.trSafe()),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.surfaceRaisedColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _infoRow(
                      AppStrings.itemsToRestore.trSafe(), '${manifest.itemCount}'),
                  _infoRow(AppStrings.documentsLabel.trSafe(),
                      '${manifest.documentCount}'),
                  _infoRow(
                      AppStrings.createdOn.trSafe(),
                      AppDateUtils.formatDisplay(
                          DateTime.tryParse(manifest.createdAt))),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<BackupCubit>().resetStatus();
            },
            child: Text(AppStrings.cancel.trSafe()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<BackupCubit>().confirmRestore();
            },
            child: Text(AppStrings.confirmRestore.trSafe()),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: KeepRemindAppBar(
        title: AppStrings.backupRestoreTitle.trSafe(),
        subtitle: AppStrings.backupRestoreSub.trSafe(),
        showBack: true,
      ),
      body: BlocConsumer<BackupCubit, BackupState>(
        listener: (context, state) {
          if (state.status == BackupOperationStatus.exportSuccess &&
              state.exportedFile != null) {
            showToast(
              context,
              AppStrings.backupCreatedToast.trSafe(),
              icon: Icons.shield_rounded,
              type: ToastType.success,
            );
          } else if (state.status == BackupOperationStatus.inspectSuccess &&
              state.preview != null) {
            _showRestorePreviewDialog(state);
          } else if (state.status == BackupOperationStatus.restoreSuccess) {
            showToast(
              context,
              AppStrings.restoreCompleteToast.trSafe(),
              icon: Icons.check_circle_rounded,
              type: ToastType.success,
            );
          } else if (state.status == BackupOperationStatus.failure &&
              state.errorMessage != null) {
            showToast(
              context,
              state.errorMessage!,
              icon: Icons.error_outline_rounded,
              type: ToastType.error,
            );
          }
        },
        builder: (context, state) {
          final isBusy = state.status == BackupOperationStatus.exporting ||
              state.status == BackupOperationStatus.inspecting ||
              state.status == BackupOperationStatus.restoring;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Security Warning Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.warningSubtleColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.accent
                          .withValues(alpha: context.isDark ? 0.35 : 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      color: context.isDark
                          ? const Color(0xFFFBBF24)
                          : const Color(0xFFB45309),
                      size: 30,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.localFirstPrivacy.trSafe(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: context.isDark
                                  ? const Color(0xFFFDE68A)
                                  : const Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppStrings.localFirstPrivacyDesc.trSafe(),
                            style: AppText.bodySmall.copyWith(
                              color: context.isDark
                                  ? const Color(0xFFFDE68A)
                                      .withValues(alpha: 0.85)
                                  : const Color(0xFF78350F),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              if (isBusy) ...[
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    state.status == BackupOperationStatus.exporting
                        ? AppStrings.creatingBackup.trSafe()
                        : state.status == BackupOperationStatus.restoring
                            ? AppStrings.restoringFiles.trSafe()
                            : AppStrings.inspectingBackup.trSafe(),
                    style: AppText.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Create Backup Card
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
                    Text(AppStrings.createNewBackup.trSafe(), style: AppText.h3),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.createNewBackupDesc.trSafe(),
                      style: AppText.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: isBusy ? null : _showCreateBackupDialog,
                      icon: const Icon(Icons.archive_rounded),
                      label: Text(AppStrings.createEncryptedBackup.trSafe()),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary),
                    ),
                    if (state.exportedFile != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => context
                            .read<BackupCubit>()
                            .shareBackup(state.exportedFile!),
                        icon: const Icon(Icons.share_rounded),
                        label: Text(AppStrings.shareLastBackup.trSafe()),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Restore Backup Card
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
                    Text(AppStrings.restoreFromBackup.trSafe(),
                        style: AppText.h3),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.restoreFromBackupDesc.trSafe(),
                      style: AppText.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: isBusy ? null : _pickAndRestore,
                      icon: const Icon(Icons.unarchive_rounded),
                      label: Text(AppStrings.selectKmbFile.trSafe()),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Text(AppStrings.backupHistory.trSafe(), style: AppText.h3),
              const SizedBox(height: 10),

              if (state.history.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.surfaceRaisedColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.cardBorderColor),
                  ),
                  child: Text(AppStrings.noBackupsRecorded.trSafe()),
                )
              else
                ...state.history.map((record) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.cardBorderColor),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.check_circle_rounded,
                          color: AppColors.safeGreen),
                      title: Text(
                        AppStrings.backupItemTitle.trSafe({
                          'id': record.backupId.substring(0, 8),
                        }),
                      ),
                      subtitle: Text(
                        '${(record.fileSize / 1024).toStringAsFixed(1)} KB • ${AppDateUtils.formatDisplay(DateTime.tryParse(record.createdAt))}',
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.safeGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          AppStrings.encryptedBadge.trSafe(),
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.safeGreen,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}
