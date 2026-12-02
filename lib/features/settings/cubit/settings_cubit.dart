import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/storage/local_file_storage.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> with WidgetsBindingObserver {
  final AppDatabase database;
  final LocalFileStorage fileStorage;
  final List<StreamSubscription<dynamic>> _dbSubscriptions = [];
  bool _isDisposing = false;
  Future<void>? _activeStatsRefresh;

  SettingsCubit({
    required this.database,
    required this.fileStorage,
  }) : super(const SettingsState()) {
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}
    loadSettings();
    _watchStorageAndRecordChanges();
  }

  void _watchStorageAndRecordChanges() {
    _dbSubscriptions.add(
      database
          .tableUpdates(
            TableUpdateQuery.onAllTables([
              database.itemDocuments,
              database.trackedItems,
              database.medicines,
              database.callReminders,
              database.backupHistory,
            ]),
          )
          .listen(
            (_) {
              if (!_isDisposing && !isClosed) {
                unawaited(refreshStorageStats());
              }
            },
            onError: (_) {},
          ),
    );
  }

  @override
  void didChangePlatformBrightness() {
    if (state.themeMode == ThemeMode.system) {
      try {
        final platformBrightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        AppColors.updateTheme(ThemeMode.system, platformBrightness);
      } catch (_) {
        AppColors.updateTheme(ThemeMode.system);
      }
      emit(state.copyWith());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isClosed) {
      unawaited(refreshStorageStats());
    }
  }

  @override
  Future<void> close() async {
    _isDisposing = true;
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    final subs = List<StreamSubscription<dynamic>>.from(_dbSubscriptions);
    _dbSubscriptions.clear();
    for (final sub in subs) {
      unawaited(sub.cancel());
    }
    try {
      await _activeStatsRefresh;
    } catch (_) {}
    return super.close();
  }

  Future<({
    int storageBytes,
    int itemsCount,
    int docsCount,
    String? lastBackup,
  })> _computeStorageStats() async {
    final activeDocs = await (database.select(database.itemDocuments)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final activeTracked = await (database.select(database.trackedItems)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final activeMeds = await (database.select(database.medicines)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final activeCalls = await (database.select(database.callReminders)
          ..where((t) => t.deletedAt.isNull()))
        .get();

    final backups = await (database.select(database.backupHistory)
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc)
          ]))
        .get();

    final diskBytes = await fileStorage.calculateDocumentsStorageUsed();
    final dbDocBytes = activeDocs.fold<int>(0, (sum, d) => sum + d.fileSize);
    final storageBytes = diskBytes > 0 ? diskBytes : dbDocBytes;

    return (
      storageBytes: storageBytes,
      itemsCount: activeTracked.length + activeMeds.length + activeCalls.length,
      docsCount: activeDocs.length,
      lastBackup: backups.isNotEmpty ? backups.first.createdAt : null,
    );
  }

  Future<void> loadSettings() async {
    emit(state.copyWith(isLoading: true));
    try {
      final settings = await database.select(database.appSettings).get();
      final map = {for (var s in settings) s.settingKey: s.settingValue};

      final themeMode = _parseThemeMode(map['theme_mode']);
      final notifEnabled = map['notifications_enabled'] != 'false';
      final remTime = map['reminder_time'] ?? '09:00';
      final stats = await _computeStorageStats();

      AppColors.updateTheme(themeMode);

      if (isClosed) return;
      emit(state.copyWith(
        themeMode: themeMode,
        notificationsEnabled: notifEnabled,
        preferredReminderTime: remTime,
        storageBytesUsed: stats.storageBytes,
        totalItemsCount: stats.itemsCount,
        totalDocumentsCount: stats.docsCount,
        lastBackupDate: stats.lastBackup,
        isLoading: false,
      ));
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(isLoading: false));
      }
    }
  }

  /// Refreshes document count, tracked records count, storage size, and last backup timestamp.
  Future<void> refreshStorageStats() {
    if (_isDisposing || isClosed) return Future<void>.value();
    if (_activeStatsRefresh != null) return _activeStatsRefresh!;
    final future = _performRefreshStorageStats();
    _activeStatsRefresh = future;
    return future.whenComplete(() {
      if (identical(_activeStatsRefresh, future)) {
        _activeStatsRefresh = null;
      }
    });
  }

  Future<void> _performRefreshStorageStats() async {
    try {
      if (_isDisposing || isClosed) return;
      final stats = await _computeStorageStats();
      if (_isDisposing || isClosed) return;
      emit(state.copyWith(
        storageBytesUsed: stats.storageBytes,
        totalItemsCount: stats.itemsCount,
        totalDocumentsCount: stats.docsCount,
        lastBackupDate: stats.lastBackup,
      ));
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    AppColors.updateTheme(mode);
    emit(state.copyWith(themeMode: mode));
    await _saveSetting('theme_mode', mode.name);
  }

  Future<void> toggleNotifications(bool enabled) async {
    emit(state.copyWith(notificationsEnabled: enabled));
    await _saveSetting('notifications_enabled', enabled ? 'true' : 'false');
  }

  Future<void> setReminderTime(String time) async {
    emit(state.copyWith(preferredReminderTime: time));
    await _saveSetting('reminder_time', time);
  }

  /// Clean up unreferenced/deleted documents from disk storage
  Future<int> cleanOrphanedFiles() async {
    try {
      final activeDocs = await (database.select(database.itemDocuments)
            ..where((tbl) => tbl.deletedAt.isNull()))
          .get();
      final activePaths = activeDocs.map((d) => d.relativePath).toSet();
      final freedBytes = await fileStorage.purgeOrphanedFiles(activePaths);
      await refreshStorageStats();
      return freedBytes;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _saveSetting(String key, String value) async {
    final existing = await (database.select(database.appSettings)
          ..where((t) => t.settingKey.equals(key)))
        .getSingleOrNull();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.into(database.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            id: existing?.id ?? key,
            settingKey: key,
            settingValue: value,
            updatedAt: nowIso,
          ),
        );
  }

  ThemeMode _parseThemeMode(String? val) {
    switch (val) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
