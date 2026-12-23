import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

/// Authenticated HTTP Client wrapper using GoogleSignIn auth headers
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }

  @override
  void close() {
    _client.close();
  }
}

/// Information about a remote backup stored on Google Drive
class RemoteBackupMetadata {
  final String id;
  final String name;
  final int sizeInBytes;
  final DateTime? modifiedTime;

  RemoteBackupMetadata({
    required this.id,
    required this.name,
    required this.sizeInBytes,
    this.modifiedTime,
  });

  String get formattedSize {
    if (sizeInBytes <= 0) return '0 KB';
    final mb = sizeInBytes / (1024 * 1024);
    if (mb >= 1.0) {
      return '${mb.toStringAsFixed(1)} MB';
    }
    final kb = sizeInBytes / 1024;
    return '${kb.toStringAsFixed(0)} KB';
  }
}

/// Service handling Google Sign-In and Google Drive AppData folder backup storage
class GoogleDriveService {
  static const String backupFileName = 'ropvatika_chat_backup.db';

  final GoogleSignIn _googleSignIn;

  GoogleDriveService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: [
                drive.DriveApi.driveAppdataScope,
              ],
            );

  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  /// Check if user is currently signed in
  Future<bool> isSignedIn() async {
    return await _googleSignIn.isSignedIn();
  }

  /// Sign in silently or with interactive prompt
  Future<GoogleSignInAccount?> signInSilently() async {
    try {
      return await _googleSignIn.signInSilently();
    } catch (e) {
      debugPrint('GoogleDriveService silent sign-in error: $e');
      return null;
    }
  }

  /// Interactive sign in
  Future<GoogleSignInAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      return account;
    } catch (e) {
      debugPrint('GoogleDriveService interactive sign-in error: $e');
      return null;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('GoogleDriveService sign-out error: $e');
    }
  }

  /// Disconnect
  Future<void> disconnect() async {
    try {
      await _googleSignIn.disconnect();
    } catch (e) {
      debugPrint('GoogleDriveService disconnect error: $e');
    }
  }

  /// Obtain an authenticated DriveApi client
  Future<drive.DriveApi?> _getDriveApi() async {
    var account = _googleSignIn.currentUser;
    account ??= await signInSilently();
    account ??= await signIn();
    if (account == null) return null;

    final authHeaders = await account.authHeaders;
    final authClient = GoogleAuthClient(authHeaders);
    return drive.DriveApi(authClient);
  }

  /// Get metadata of existing remote backup in appDataFolder
  Future<RemoteBackupMetadata?> getRemoteBackupMetadata() async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) return null;

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id, name, size, modifiedTime)',
      );

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final f = fileList.files!.first;
        return RemoteBackupMetadata(
          id: f.id ?? '',
          name: f.name ?? backupFileName,
          sizeInBytes: int.tryParse(f.size ?? '0') ?? 0,
          modifiedTime: f.modifiedTime,
        );
      }
      return null;
    } catch (e) {
      debugPrint('Error retrieving remote backup metadata: $e');
      return null;
    }
  }

  /// Upload backup file to Google Drive AppData folder
  /// Returns a stream of progress values from 0.0 to 1.0
  Stream<double> uploadBackupFile(File backupFile) async* {
    yield 0.1;
    if (!await backupFile.exists()) {
      yield 1.0;
      return;
    }

    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) {
        debugPrint('Cannot upload to Google Drive: User not authenticated.');
        yield 1.0;
        return;
      }

      yield 0.3;
      final fileLength = await backupFile.length();
      final media = drive.Media(backupFile.openRead(), fileLength);

      // Check if file already exists in appDataFolder
      final existingList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id, name)',
      );

      yield 0.6;
      if (existingList.files != null && existingList.files!.isNotEmpty) {
        final existingId = existingList.files!.first.id!;
        final driveFile = drive.File();
        await driveApi.files.update(
          driveFile,
          existingId,
          uploadMedia: media,
        );
      } else {
        final driveFile = drive.File()
          ..name = backupFileName
          ..parents = ['appDataFolder'];
        await driveApi.files.create(
          driveFile,
          uploadMedia: media,
        );
      }

      yield 0.95;
      yield 1.0;
    } catch (e) {
      debugPrint('Google Drive upload error: $e');
      yield 1.0;
    }
  }

  /// Download backup file from Google Drive AppData folder to destination
  Future<bool> downloadBackupFile(File destinationFile) async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) return false;

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id, name, size)',
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        return false;
      }

      final fileId = fileList.files!.first.id!;
      final response = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      if (!await destinationFile.parent.exists()) {
        await destinationFile.parent.create(recursive: true);
      }

      final sink = destinationFile.openWrite();
      await response.stream.pipe(sink);
      await sink.close();
      return true;
    } catch (e) {
      debugPrint('Google Drive download error: $e');
      return false;
    }
  }

  /// Delete remote backup file
  Future<bool> deleteRemoteBackup() async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) return false;

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$backupFileName' and trashed = false",
        $fields: 'files(id)',
      );

      if (fileList.files != null) {
        for (final f in fileList.files!) {
          if (f.id != null) {
            await driveApi.files.delete(f.id!);
          }
        }
      }
      return true;
    } catch (e) {
      debugPrint('Google Drive delete error: $e');
      return false;
    }
  }
}
