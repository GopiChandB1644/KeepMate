import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/backup/backup_export_service.dart';
import '../../../../core/backup/backup_import_service.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_strings.dart';
import 'backup_state.dart';

class BackupCubit extends Cubit<BackupState> {
  final BackupExportService exportService;
  final BackupImportService importService;
  final AppDatabase database;

  BackupCubit({
    required this.exportService,
    required this.importService,
    required this.database,
  }) : super(const BackupState()) {
    loadHistory();
  }

  Future<void> loadHistory() async {
    try {
      final records = await (database.select(database.backupHistory)
            ..orderBy([
              (t) =>
                  OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
            ]))
          .get();
      emit(state.copyWith(history: records));
    } catch (_) {}
  }

  Future<void> createBackup({required String password}) async {
    emit(state.copyWith(
        status: BackupOperationStatus.exporting, errorMessage: null));
    try {
      final file = await exportService.createBackup(password: password);
      await loadHistory();
      emit(state.copyWith(
        status: BackupOperationStatus.exportSuccess,
        exportedFile: file,
        successMessage: AppStrings.backupCreatedSuccess.trSafe(),
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BackupOperationStatus.failure,
        errorMessage: AppStrings.backupFailedError.trSafe({'error': '$e'}),
      ));
    }
  }

  Future<void> inspectBackupFile({
    required File file,
    required String password,
  }) async {
    emit(state.copyWith(
        status: BackupOperationStatus.inspecting, errorMessage: null));
    try {
      final preview = await importService.inspectBackup(
        backupFile: file,
        password: password,
      );
      emit(state.copyWith(
        status: BackupOperationStatus.inspectSuccess,
        preview: preview,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BackupOperationStatus.failure,
        errorMessage: AppStrings.cannotOpenBackupError.trSafe({
          'error': e.toString().replaceAll('Exception: ', ''),
        }),
      ));
    }
  }

  Future<void> confirmRestore() async {
    final preview = state.preview;
    if (preview == null) return;

    emit(state.copyWith(
        status: BackupOperationStatus.restoring, errorMessage: null));
    try {
      await importService.executeRestore(preview);
      await loadHistory();
      emit(state.copyWith(
        status: BackupOperationStatus.restoreSuccess,
        clearPreview: true,
        successMessage: AppStrings.backupRestoredSuccess.trSafe(),
      ));
    } catch (e) {
      emit(state.copyWith(
        status: BackupOperationStatus.failure,
        errorMessage: AppStrings.restoreFailedError.trSafe({'error': '$e'}),
      ));
    }
  }

  Future<void> shareBackup(File file) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: AppStrings.backupShareSubject.trSafe(),
          text: AppStrings.backupShareText.trSafe(),
        ),
      );
    } catch (e) {
      emit(state.copyWith(
        errorMessage: AppStrings.shareMenuError.trSafe({'error': '$e'}),
      ));
    }
  }

  void resetStatus() {
    emit(state.copyWith(
        status: BackupOperationStatus.idle,
        errorMessage: null,
        successMessage: null));
  }
}
