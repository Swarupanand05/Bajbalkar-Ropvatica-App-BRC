import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';

class LinkedDeviceItem {
  final String id;
  final String deviceName;
  final String platform;
  final bool isPrimary;
  final String memberName;
  final String status;
  final String lastActive;

  LinkedDeviceItem({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.isPrimary,
    required this.memberName,
    required this.status,
    required this.lastActive,
  });

  factory LinkedDeviceItem.fromJson(Map<String, dynamic> json) {
    final isPrimary = json['isPrimary'] == true;
    final statusVal = json['status'];
    final isActive = statusVal == 0 || statusVal == 'Active' || statusVal == 'active';
    
    return LinkedDeviceItem(
      id: json['id']?.toString() ?? '',
      deviceName: json['deviceName']?.toString() ?? 'Android Device',
      platform: json['platform']?.toString() ?? 'Android',
      isPrimary: isPrimary,
      memberName: json['memberName']?.toString() ?? (isPrimary ? 'Owner Device' : 'Staff Member'),
      status: isActive ? 'Online 🟢' : 'Offline ⚪',
      lastActive: json['lastActiveAt'] != null ? 'Active recently' : 'Active Now',
    );
  }
}

class DeviceLinkSessionData {
  final String linkingCode;
  final String qrNonce;
  final DateTime expiresAt;

  DeviceLinkSessionData({
    required this.linkingCode,
    required this.qrNonce,
    required this.expiresAt,
  });

  factory DeviceLinkSessionData.fromJson(Map<String, dynamic> json) {
    return DeviceLinkSessionData(
      linkingCode: json['linkingCode']?.toString() ?? '849-210',
      qrNonce: json['qrNonce']?.toString() ?? '',
      expiresAt: json['expiresAt'] != null 
          ? DateTime.tryParse(json['expiresAt'].toString()) ?? DateTime.now().add(const Duration(minutes: 5))
          : DateTime.now().add(const Duration(minutes: 5)),
    );
  }
}

class DeviceNotifier extends ChangeNotifier {
  final ApiClient apiClient;

  List<LinkedDeviceItem> _devices = [];
  DeviceLinkSessionData? _activeSession;
  bool _isLoading = false;
  String? _error;

  DeviceNotifier({required this.apiClient});

  List<LinkedDeviceItem> get devices => _devices;
  DeviceLinkSessionData? get activeSession => _activeSession;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchLinkedDevices() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await apiClient.get(ApiEndpoints.businessDevices);
      if (res.statusCode == 200 && res.data is List) {
        _devices = (res.data as List)
            .map((item) => LinkedDeviceItem.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[DeviceNotifier] Error loading devices: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<DeviceLinkSessionData?> generateLinkQr() async {
    try {
      final res = await apiClient.post(ApiEndpoints.businessDeviceQrGenerate, data: {});
      if (res.statusCode == 200 && res.data != null) {
        _activeSession = DeviceLinkSessionData.fromJson(res.data as Map<String, dynamic>);
        notifyListeners();
        return _activeSession;
      }
    } catch (e) {
      debugPrint('[DeviceNotifier] Error generating QR session: $e');
    }
    return null;
  }

  Future<bool> revokeDevice(String deviceId) async {
    final previousList = List<LinkedDeviceItem>.from(_devices);
    _devices.removeWhere((d) => d.id == deviceId);
    notifyListeners();

    try {
      final res = await apiClient.delete(ApiEndpoints.businessDeviceRevoke(deviceId));
      if (res.statusCode == 200) {
        return true;
      } else {
        _devices = previousList;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('[DeviceNotifier] Error revoking device: $e');
      _devices = previousList;
      notifyListeners();
      return false;
    }
  }

  Future<bool> claimDeviceLink({
    required String qrNonce,
    String? deviceName,
    String? platform,
  }) async {
    try {
      final res = await apiClient.post(
        ApiEndpoints.businessDeviceQrClaim,
        data: {
          'qrNonce': qrNonce,
          'deviceName': deviceName ?? 'Android Staff Device',
          'platform': platform ?? 'android',
        },
      );
      if (res.statusCode == 200) {
        await fetchLinkedDevices();
        return true;
      }
    } catch (e) {
      debugPrint('[DeviceNotifier] Error claiming device: $e');
    }
    return false;
  }
}
