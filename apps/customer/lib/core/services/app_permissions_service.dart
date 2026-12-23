import 'package:flutter/services.dart';

/// Service to handle native Android runtime permission requests for
/// contacts, microphone, notifications, camera, location, and photos/videos.
class AppPermissionsService {
  static const MethodChannel _channel = MethodChannel('com.ropvatika.customer/permissions');

  /// Prompts the Android OS system runtime permission dialogs for:
  /// - Contacts (READ_CONTACTS, WRITE_CONTACTS)
  /// - Microphone (RECORD_AUDIO)
  /// - Notifications (POST_NOTIFICATIONS on Android 13+)
  /// - Camera (CAMERA)
  /// - Location (ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION)
  /// - Photos & Videos (READ_MEDIA_VIDEO, READ_MEDIA_IMAGES, READ_EXTERNAL_STORAGE)
  static Future<Map<String, bool>> requestAppPermissions() async {
    try {
      final res = await _channel.invokeMapMethod<String, bool>('requestAppPermissions');
      return res ?? {};
    } catch (e) {
      return {};
    }
  }

  /// Checks the current granted state of the permissions.
  static Future<Map<String, bool>> checkPermissionStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, bool>('checkPermissionStatus');
      return res ?? {};
    } catch (e) {
      return {};
    }
  }
}
