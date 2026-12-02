import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepremind/core/database/app_database.dart';
import 'package:keepremind/core/storage/local_file_storage.dart';
import 'package:keepremind/features/document_vault/cubit/vault_cubit.dart';
import 'package:keepremind/features/settings/cubit/settings_cubit.dart';

class _FakeLocalFileStorage extends LocalFileStorage {
  int _diskBytes = 0;

  @override
  Future<StoredFileMetadata> saveFile({
    required File sourceFile,
    String? preferredSubfolder,
  }) async {
    final len = await sourceFile.length();
    _diskBytes += len;
    return StoredFileMetadata(
      fileName: sourceFile.uri.pathSegments.last,
      relativePath: 'documents/${sourceFile.uri.pathSegments.last}',
      fileSize: len,
      checksum: 'sha256-test',
      absolutePath: sourceFile.path,
    );
  }

  @override
  Future<bool> deleteFile(String relativePath) async {
    _diskBytes = 0;
    return true;
  }

  @override
  Future<int> calculateDocumentsStorageUsed() async => _diskBytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsCubit Reactive Device Storage Stats', () {
    late Directory tempDir;
    late AppDatabase db;
    late _FakeLocalFileStorage storage;
    late SettingsCubit settingsCubit;
    late VaultCubit vaultCubit;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('keepremind_vault_stats_');
      db = AppDatabase(NativeDatabase.memory());
      storage = _FakeLocalFileStorage();
      settingsCubit = SettingsCubit(database: db, fileStorage: storage);
      vaultCubit = VaultCubit(database: db, fileStorage: storage);
      await settingsCubit.loadSettings();
    });

    tearDown(() async {
      await vaultCubit.close();
      await settingsCubit.close();
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
        'Uploading and deleting a Vault document updates Settings storage counts automatically',
        () async {
      expect(settingsCubit.state.totalDocumentsCount, 0);
      expect(settingsCubit.state.storageBytesUsed, 0);

      final sampleFile = File('${tempDir.path}/passport_scan.pdf');
      await sampleFile.writeAsBytes(List<int>.filled(2048, 42));

      final inserted = await vaultCubit.uploadDocument(file: sampleFile);
      expect(inserted, isNotNull);

      // Allow Drift reactive watch stream + refreshStorageStats to settle
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(settingsCubit.state.totalDocumentsCount, 1);
      expect(settingsCubit.state.storageBytesUsed, 2048);
      expect(settingsCubit.state.formattedStorageUsed, '2.0 KB');

      // Deleting the document decrements active document count & storage used
      await vaultCubit.deleteDocument(inserted!);
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(settingsCubit.state.totalDocumentsCount, 0);
      expect(settingsCubit.state.storageBytesUsed, 0);
    });

    test(
        'Adding TrackedItem, Medicine, and CallReminder updates totalItemsCount reactively',
        () async {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      expect(settingsCubit.state.totalItemsCount, 0);

      await db.into(db.trackedItems).insert(TrackedItemsCompanion.insert(
            id: 'item-1',
            category: 'life_pocket',
            subcategory: 'bill',
            title: 'Power Bill',
            status: 'active',
            createdAt: nowIso,
            updatedAt: nowIso,
          ));
      await db.into(db.medicines).insert(MedicinesCompanion.insert(
            id: 'med-1',
            name: 'Vitamin D3',
            medicineType: 'tablet',
            dosage: '1 tablet',
            instructions: 'after_food',
            startDate: '2026-12-02',
            createdAt: nowIso,
            updatedAt: nowIso,
          ));
      await db.into(db.callReminders).insert(CallRemindersCompanion.insert(
            id: 'call-1',
            contactName: 'Amma',
            phoneNumber: '9876543210',
            callTime: '19:00',
            createdAt: nowIso,
            updatedAt: nowIso,
          ));

      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(settingsCubit.state.totalItemsCount, 3);
    });
  });
}
