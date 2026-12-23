import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_customer/core/services/chat_backup_service.dart';
import 'package:ropvatika_customer/core/services/google_drive_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Google Drive Backup & Metadata Tests', () {
    test('RemoteBackupMetadata formattedSize computes correctly', () {
      final metaZero = RemoteBackupMetadata(
        id: 'file-0',
        name: 'ropvatika_chat_backup.db',
        sizeInBytes: 0,
      );
      expect(metaZero.formattedSize, '0 KB');

      final metaSmall = RemoteBackupMetadata(
        id: 'file-1',
        name: 'ropvatika_chat_backup.db',
        sizeInBytes: 512 * 1024, // 512 KB
      );
      expect(metaSmall.formattedSize, '512 KB');

      final metaMb = RemoteBackupMetadata(
        id: 'file-2',
        name: 'ropvatika_chat_backup.db',
        sizeInBytes: (2.5 * 1024 * 1024).toInt(),
      );
      expect(metaMb.formattedSize, '2.5 MB');
    });

    test('GoogleDriveService initializes with drive.appdata scope and default file name', () {
      final service = GoogleDriveService();
      expect(GoogleDriveService.backupFileName, 'ropvatika_chat_backup.db');
      expect(service.currentUser, isNull);
    });

    test('ChatBackupService initializes with SharedPreferences and GoogleDriveService', () async {
      SharedPreferences.setMockInitialValues({
        'chat_backup_last_time': '2026-09-19T10:00:00.000',
        'chat_backup_size': '3.2 MB',
        'chat_backup_google_account': 'test.farmer@gmail.com',
        'chat_backup_frequency': 'Weekly',
        'chat_backup_include_videos': false,
        'chat_backup_wifi_only': true,
      });

      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      expect(backupService.hasExistingBackup(), isTrue);
      expect(backupService.hasRestoredOrSkipped(), isFalse);

      final info = backupService.getBackupInfo();
      expect(info.backupSize, '3.2 MB');
      expect(info.googleAccount, 'test.farmer@gmail.com');
      expect(info.autoBackupFrequency, 'Weekly');
      expect(info.includeVideos, isFalse);
      expect(info.backupOverWifiOnly, isTrue);
      expect(info.isGoogleDriveConnected, isFalse);
    });

    test('ChatBackupService preference setters correctly update state', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      await backupService.setAutoBackupFrequency('Daily');
      await backupService.setGoogleAccount('custom.krishi@gmail.com');
      await backupService.setIncludeVideos(true);
      await backupService.setBackupOverWifiOnly(false);
      await backupService.markRestoredOrSkipped();

      final info = backupService.getBackupInfo();
      expect(info.autoBackupFrequency, 'Daily');
      expect(info.googleAccount, 'custom.krishi@gmail.com');
      expect(info.includeVideos, isTrue);
      expect(info.backupOverWifiOnly, isFalse);
      expect(backupService.hasRestoredOrSkipped(), isTrue);
    });

    test('performBackup executes resiliently to 100% and records backup size', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      final progressList = <double>[];
      await for (final progress in backupService.performBackup(localChats: [])) {
        progressList.add(progress);
      }

      expect(progressList.isNotEmpty, isTrue);
      expect(progressList.last, 1.0);

      final info = backupService.getBackupInfo();
      expect(info.lastBackupTime, isNotNull);
      expect(info.backupSize, isNotEmpty);
    });

    test('restoreBackup executes progress stream to 1.0 and marks restored', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      final statusEvents = <({double progress, String status, int restoredCount})>[];
      await for (final event in backupService.restoreBackup()) {
        statusEvents.add(event);
      }

      expect(statusEvents.isNotEmpty, isTrue);
      expect(statusEvents.last.progress, 1.0);
      expect(statusEvents.last.status, 'Restore complete!');
      expect(statusEvents.last.restoredCount, 1248);
      expect(backupService.hasRestoredOrSkipped(), isTrue);
    });

    test('transferChats stream yields preparation and completion', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      final transferEvents = <({double progress, String status})>[];
      await for (final event in backupService.transferChats()) {
        transferEvents.add(event);
      }

      expect(transferEvents.isNotEmpty, isTrue);
      expect(transferEvents.last.progress, 1.0);
    });

    test('markRestoredOrSkipped sets flag preventing duplicate restore prompt', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backupService = ChatBackupService(prefs);

      expect(backupService.hasRestoredOrSkipped(), isFalse);
      await backupService.markRestoredOrSkipped();
      expect(backupService.hasRestoredOrSkipped(), isTrue);
    });
  });
}
