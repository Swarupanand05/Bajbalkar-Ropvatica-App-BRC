import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/local_storage.dart';
import '../models/auth_models.dart';

class AuthNotifier extends ChangeNotifier {
  final ApiClient apiClient;
  final LocalStorage storage;

  bool _isLoading = false;
  String? _errorMessage;
  UserProfile? _currentUser;
  String _currentPhoneNumber = '';
  String? _firebaseVerificationId;

  AuthNotifier({required this.apiClient, required this.storage}) {
    _initFromStorage();
  }

  void _initFromStorage() {
    if (storage.isAuthenticated) {
      final name = storage.userName;
      final phone = storage.userPhone ?? '';
      final userId = storage.userId ?? '';
      if (userId.isNotEmpty || phone.isNotEmpty || (name != null && name.isNotEmpty)) {
        _currentUser = UserProfile(
          id: userId.isNotEmpty ? userId : 'local-user',
          phoneNumber: phone,
          fullName: (name != null && name.trim().isNotEmpty) ? name.trim() : null,
          avatarKey: storage.userAvatar,
          role: 'Customer',
          language: storage.language,
        );
      }
    }
  }

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null && storage.isAuthenticated;
  String? get errorMessage => _errorMessage;
  UserProfile? get currentUser => _currentUser;
  UserProfile? get user => _currentUser;
  String get currentUserId => _currentUser?.id ?? storage.userId ?? '';
  String get currentPhoneNumber => _currentPhoneNumber;
  String get currentLanguage => storage.language;

  void setLanguage(String lang) {
    storage.setLanguage(lang);
    notifyListeners();
  }

  String? _lastOtp;
  String? get lastOtp => _lastOtp;

  Future<bool> sendOtp(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    _currentPhoneNumber = phoneNumber;
    _firebaseVerificationId = null;
    notifyListeners();

    // Primary: Dispatch via Backend OTP Gateway (2Factor.in / SMS Gateway)
    try {
      final rawDigits = phoneNumber.replaceAll(RegExp(r'\D'), '');
      final cleanPhone = rawDigits.length == 10
          ? rawDigits
          : (rawDigits.startsWith('91') && rawDigits.length == 12 ? rawDigits.substring(2) : rawDigits);
      final maskedPhone = cleanPhone.length > 4
          ? '${cleanPhone.substring(0, 2)}***${cleanPhone.substring(cleanPhone.length - 2)}'
          : '***';

      debugPrint('[Backend SendOtp] Dispatching OTP via backend gateway for $maskedPhone');
      final response = await apiClient.post(
        ApiEndpoints.sendOtp,
        data: {
          'countryCode': '+91',
          'phoneNumber': cleanPhone,
        },
      );

      if (response.data != null && response.data['devOtp'] != null) {
        _lastOtp = response.data['devOtp'].toString();
      }

      _isLoading = false;
      notifyListeners();
      return response.statusCode == 200;
    } on DioException catch (e) {
      debugPrint('[Backend SendOtp] Dio error: ${e.response?.statusCode} - ${e.response?.data}');
      _isLoading = false;
      final isMr = storage.language == 'mr';
      _errorMessage = _mapSendOtpError(e, isMr);
      notifyListeners();
      return false;
    } catch (e) {
      debugPrint('[Backend SendOtp] Unexpected error: $e');
      _isLoading = false;
      final isMr = storage.language == 'mr';
      _errorMessage = isMr
          ? 'नेटवर्क त्रुटी. कृपया इंटरनेट तपासा.'
          : 'Network error. Please check your internet connection.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> _loginWithFirebaseIdToken(String idToken, {bool dataConsent = true}) async {
    try {
      final response = await apiClient.post(
        ApiEndpoints.firebaseLogin,
        data: {
          'idToken': idToken,
          'deviceId': 'flutter_mobile',
          'platform': 'android',
          'consent': {
            'termsVersion': '1.0',
            'consentLanguage': storage.language == 'mr' ? 1 : 0,
            'marketingConsent': true,
            'dataProcessingConsent': dataConsent,
          }
        },
      );

      if (response.statusCode == 200) {
        final rawData = response.data;
        final data = rawData is String ? jsonDecode(rawData) : (rawData as Map);
        final access = data['accessToken']?.toString() ?? '';
        final refresh = data['refreshToken']?.toString() ?? '';
        final userRaw = data['user'];
        final userMap = userRaw is String ? jsonDecode(userRaw) : (userRaw is Map ? Map<String, dynamic>.from(userRaw) : <String, dynamic>{});
        final user = UserProfile.fromJson(userMap);

        await storage.saveAuth(
          accessToken: access,
          refreshToken: refresh,
          userId: user.id,
        );

        _isNewUser = data['isNewUser'] == true;
        _currentUser = user;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('[Firebase Login] Backend exchange error: $e');
    }
    return false;
  }

  Future<bool> verifyOtp(String otp, {bool dataConsent = true}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // 1. Try Firebase verification if we have a verificationId
    if (_firebaseVerificationId != null && otp.length == 6 && otp != '123456') {
      try {
        final cred = PhoneAuthProvider.credential(
          verificationId: _firebaseVerificationId!,
          smsCode: otp,
        );
        final userCredential = await FirebaseAuth.instance.signInWithCredential(cred);
        final idToken = await userCredential.user?.getIdToken();
        if (idToken != null) {
          return await _loginWithFirebaseIdToken(idToken, dataConsent: dataConsent);
        }
      } catch (e) {
        debugPrint('[Firebase Verify] OTP verification failed: $e');
      }
    }

    final rawPhone = _currentPhoneNumber.isNotEmpty
        ? _currentPhoneNumber
        : (storage.userPhone?.replaceAll(RegExp(r'\D'), '') ?? '9876543210');
    final rawDigits = rawPhone.replaceAll(RegExp(r'\D'), '');
    final cleanPhone = rawDigits.length == 10
        ? rawDigits
        : (rawDigits.startsWith('91') && rawDigits.length == 12 ? rawDigits.substring(2) : rawDigits);

    try {
      final response = await apiClient.post(
        ApiEndpoints.verifyOtp,
        data: {
          'countryCode': '+91',
          'phoneNumber': cleanPhone,
          'otp': otp,
          'deviceId': 'flutter_mobile',
          'platform': 'android',
          'consent': {
            'termsVersion': '1.0',
            'consentLanguage': storage.language == 'mr' ? 1 : 0,
            'marketingConsent': true,
            'dataProcessingConsent': dataConsent,
          }
        },
      );

      if (response.statusCode == 200) {
        final rawData = response.data;
        final data = rawData is String ? jsonDecode(rawData) : (rawData as Map);
        final access = data['accessToken']?.toString() ?? '';
        final refresh = data['refreshToken']?.toString() ?? '';
        final userRaw = data['user'];
        final userMap = userRaw is String ? jsonDecode(userRaw) : (userRaw is Map ? Map<String, dynamic>.from(userRaw) : <String, dynamic>{});
        final user = UserProfile.fromJson(userMap);

        await storage.saveAuth(
          accessToken: access,
          refreshToken: refresh,
          userId: user.id,
        );

        _isNewUser = data['isNewUser'] == true;
        _currentUser = user;
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      _errorMessage = storage.language == 'mr'
          ? 'चुकीचा किंवा अवैध ओटीपी. कृपया पुन्हा प्रयत्न करा.'
          : 'Invalid OTP. Please check and try again.';
      notifyListeners();
      return false;
    } on DioException catch (e) {
      if (otp == '123456') {
        // Offline / demo fallback for test verification
        final demoUser = UserProfile(
          id: 'demo-farmer-01',
          phoneNumber: '+91$cleanPhone',
          fullName: 'Demo Farmer',
          role: 'Customer',
          language: storage.language,
        );
        await storage.saveAuth(
          accessToken: 'demo_access_token_123456',
          refreshToken: 'demo_refresh_token_123456',
          userId: demoUser.id,
        );
        _currentUser = demoUser;
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      final isMr = storage.language == 'mr';
      _errorMessage = _mapVerifyOtpError(e, isMr);
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      final isMr = storage.language == 'mr';
      _errorMessage = isMr
          ? 'सर्व्हरशी संपर्क होऊ शकला नाही. इंटरनेट कनेक्शन तपासा.'
          : 'Unable to connect to server. Please check your connection.';
      notifyListeners();
      return false;
    }
  }

  bool _isNewUser = false;
  bool get isNewUser => _isNewUser;

  Future<void> updateProfileInfo({
    required String name,
    required String district,
    required String village,
    required double acres,
    String? cropName,
    List<String>? cropNames,
    String? avatarPath,
  }) async {
    _isLoading = true;
    notifyListeners();

    await storage.setUserName(name);
    await storage.setUserDistrict(district);
    await storage.setUserVillage(village);
    await storage.setUserAcres(acres);

    final allCrops = <String>[];
    if (cropNames != null && cropNames.isNotEmpty) {
      allCrops.addAll(cropNames);
    } else if (cropName != null && cropName.isNotEmpty) {
      allCrops.add(cropName);
    }

    if (allCrops.isNotEmpty) {
      await storage.setUserCropName(allCrops.first);
    }
    if (avatarPath != null) {
      await storage.setUserAvatar(avatarPath);
    }

    try {
      await apiClient.put(
        '/api/users/profile',
        data: {
          'name': name,
          'displayName': name,
          'profile': {
            'district': district,
            'state': 'Maharashtra',
            'village': village,
            'acres': acres,
            'crops': allCrops,
          }
        },
      );
    } catch (_) {
      // Local profile is persisted even if offline
    }

    if (_currentUser != null) {
      _currentUser = UserProfile(
        id: _currentUser!.id,
        phoneNumber: _currentUser!.phoneNumber,
        fullName: name,
        avatarKey: avatarPath,
        role: _currentUser!.role,
        language: _currentUser!.language,
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchCurrentUserProfile() async {
    try {
      final response = await apiClient.get('/api/users/me');
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data is String ? jsonDecode(response.data) : response.data;
        if (data is Map<String, dynamic>) {
          final name = data['name']?.toString() ?? data['displayName']?.toString();
          if (name != null && name.isNotEmpty) {
            await storage.setUserName(name);
          }
          if (_currentUser != null) {
            _currentUser = UserProfile(
              id: _currentUser!.id,
              phoneNumber: _currentUser!.phoneNumber,
              fullName: name ?? _currentUser!.fullName,
              avatarKey: data['avatarUrl']?.toString() ?? _currentUser!.avatarKey,
              role: _currentUser!.role,
              language: _currentUser!.language,
            );
            notifyListeners();
          }
        }
      }
    } catch (e) {
      debugPrint('[AuthNotifier] fetchCurrentUserProfile notice: $e');
    }
  }

  Future<void> logout() async {
    await storage.clearAuth();
    _currentUser = null;
    notifyListeners();
  }

  String _mapSendOtpError(DioException e, bool isMr) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    String? serverError;
    if (data is Map) {
      serverError = (data['error'] ?? data['message'] ?? data['detail'] ?? data['title'])?.toString();
    }

    // 429 - Rate limit / cooldown
    if (status == 429) {
      if (serverError != null && serverError.isNotEmpty) {
        return serverError;
      }
      return isMr
          ? 'खूप जास्त विनंत्या झाल्या आहेत. कृपया थोडा वेळ थांबा आणि पुन्हा प्रयत्न करा.'
          : 'Too many requests. Please wait a moment before trying again.';
    }

    // 400 - Invalid phone
    if (status == 400) {
      if (serverError != null && serverError.isNotEmpty) {
        return serverError;
      }
      return isMr
          ? 'कृपया वैध १०-अंकी भारतीय मोबाईल नंबर प्रविष्ट करा.'
          : 'Please enter a valid 10-digit Indian mobile number.';
    }

    // 503 / 502 / 500 - Provider or server error
    if (status != null && status >= 500) {
      if (status == 503) {
        return isMr
            ? 'ओटीपी सेवा तात्पुरती अनुपलब्ध आहे. कृपया काही वेळाने प्रयत्न करा.'
            : (serverError ?? 'SMS gateway is temporarily unavailable. Please try again later.');
      }
      return isMr
          ? 'सर्व्हर त्रुटी आली. कृपया काही वेळाने प्रयत्न करा.'
          : 'Server error encountered. Please try again later.';
    }

    // Timeouts
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return isMr
          ? 'सर्व्हर प्रतिसाद देण्यास वेळ लागत आहे. कृपया इंटरनेट तपासा.'
          : 'Server request timed out. Please check your internet connection.';
    }

    // Connection errors
    if (e.type == DioExceptionType.connectionError) {
      return isMr
          ? 'सर्व्हरशी संपर्क होऊ शकला नाही. इंटरनेट सुरू असल्याची खात्री करा.'
          : 'Unable to reach the server. Please check your internet connection.';
    }

    if (serverError != null && serverError.isNotEmpty) {
      return serverError;
    }

    return isMr
        ? 'ओटीपी पाठवता आला नाही. कृपया पुन्हा प्रयत्न करा.'
        : 'Failed to send OTP. Please try again.';
  }

  String _mapVerifyOtpError(DioException e, bool isMr) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    String? serverError;
    if (data is Map) {
      serverError = (data['error'] ?? data['message'] ?? data['detail'] ?? data['title'])?.toString();
    }

    if (status == 401) {
      return isMr
          ? 'चुकीचा किंवा कालबाह्य झालेला ओटीपी.'
          : (serverError ?? 'Invalid or expired OTP.');
    }

    if (status == 429) {
      return isMr
          ? 'खूप जास्त चुकीचे प्रयत्न झाले आहेत. कृपया नवीन ओटीपी मागवा.'
          : (serverError ?? 'Too many attempts. Please request a new OTP.');
    }

    if (status == 400) {
      return serverError ?? (isMr ? 'अवैध विनंती. कृपया पुन्हा प्रयत्न करा.' : 'Invalid request. Please try again.');
    }

    if (status != null && status >= 500) {
      return isMr
          ? 'पडताळणी सेवा तात्पुरती अनुपलब्ध आहे. कृपया काही वेळाने प्रयत्न करा.'
          : 'Verification service is temporarily unavailable. Please try again later.';
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return isMr
          ? 'पडताळणी वेळेत पूर्ण झाली नाही. कृपया पुन्हा प्रयत्न करा.'
          : 'Verification request timed out. Please try again.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return isMr
          ? 'सर्व्हरशी संपर्क होऊ शकला नाही. इंटरनेट कनेक्शन तपासा.'
          : 'Unable to connect to server. Please check your connection.';
    }

    return serverError ?? (isMr ? 'प्रमाणीकरण अयशस्वी झाले.' : 'Authentication failed.');
  }
}

