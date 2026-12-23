import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/local_storage.dart';
import '../../../core/constants/api_endpoints.dart';

class AuthNotifier extends ChangeNotifier {
  final ConsultantApiClient apiClient;
  final LocalStorage storage;

  bool _isLoading = false;
  String? _errorMessage;
  String _phone = '';

  AuthNotifier({required this.apiClient, required this.storage});

  bool get isLoading       => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => storage.isAuthenticated;
  String get language      => storage.language;
  String get userRole      => storage.userRole;

  Future<bool> sendOtp(String phone) async {
    _isLoading = true;
    _errorMessage = null;
    _phone = phone;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ConsultantApiEndpoints.sendOtp,
        data: {'countryCode': '+91', 'phoneNumber': phone},
      );
      _isLoading = false;
      notifyListeners();
      return res.statusCode == 200;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to send OTP: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyOtp(String otp) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ConsultantApiEndpoints.verifyOtp,
        data: {
          'countryCode': '+91',
          'phoneNumber': _phone,
          'otp': otp,
          'deviceId': 'consultant_app',
          'platform': 'android',
          'consent': {'termsVersion': '1.0', 'consentLanguage': 0, 'dataProcessingConsent': true},
        },
      );

      if (res.statusCode == 200) {
        final data = res.data;
        await storage.saveAuth(
          accessToken: data['accessToken'],
          refreshToken: data['refreshToken'],
          userId: data['user']['id'],
          role: data['user']['role'] ?? 'Consultant',
        );
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      _errorMessage = 'Invalid OTP. Please try again.';
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Verification error: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final currentRefresh = storage.refreshToken;
    if (currentRefresh != null && currentRefresh.isNotEmpty) {
      try {
        await apiClient.post(
          ConsultantApiEndpoints.logout,
          data: {'refreshToken': currentRefresh},
        );
      } catch (_) {}
    }
    await storage.clearAuth();
    notifyListeners();
  }
}
