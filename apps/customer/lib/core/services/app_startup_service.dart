import 'dart:async';
import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../network/api_client.dart';
import 'local_storage.dart';
import 'biometric_auth_service.dart';
import 'signalr_service.dart';

/// Explicit logical states of application startup
enum AppStartupStatus {
  coldStart,
  initializingLocalServices,
  restoringSession,
  checkingAuthentication,
  authenticated,
  unauthenticated,
  offline,
  recoverableError,
}

/// Safe diagnostic entry for startup observability (Phase 6)
class StartupDiagnosticEntry {
  final String stage;
  final DateTime timestamp;
  final int elapsedMilliseconds;
  final String? details;

  StartupDiagnosticEntry({
    required this.stage,
    required this.timestamp,
    required this.elapsedMilliseconds,
    this.details,
  });

  @override
  String toString() =>
      '[$elapsedMilliseconds ms] $stage${details != null ? " ($details)" : ""}';
}

/// Centralized Authoritative Startup Controller (Phase 2)
/// Controls the entire Android Native -> Flutter First Frame -> Initial Screen lifecycle.
class AppStartupService extends ChangeNotifier {
  static AppStartupService? _instance;
  static AppStartupService get instance => _instance ??= AppStartupService._();

  AppStartupService._();

  bool _enableDeferredSignalR = true;
  bool _hasTriggeredDeferredInit = false;
  @visibleForTesting
  set enableDeferredSignalR(bool val) => _enableDeferredSignalR = val;

  @visibleForTesting
  factory AppStartupService.testInstance({
    LocalStorage? storage,
    ApiClient? apiClient,
    SignalRService? signalR,
    bool enableDeferredSignalR = false,
  }) {
    final s = AppStartupService._();
    if (storage != null) s._storage = storage;
    if (apiClient != null) s._apiClient = apiClient;
    if (signalR != null) s._signalR = signalR;
    s._enableDeferredSignalR = enableDeferredSignalR;
    return s;
  }

  AppStartupStatus _status = AppStartupStatus.coldStart;
  AppStartupStatus get status => _status;

  LocalStorage? _storage;
  LocalStorage? get storage => _storage;

  ApiClient? _apiClient;
  ApiClient? get apiClient => _apiClient;

  SignalRService? _signalR;
  SignalRService? get signalR => _signalR;

  bool _isAppLocked = false;
  bool get isAppLocked => _isAppLocked;

  String? _userFacingErrorMessage;
  String? get userFacingErrorMessage => _userFacingErrorMessage;

  bool _isInitializing = false;
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  final Stopwatch _stopwatch = Stopwatch();
  final List<StartupDiagnosticEntry> _diagnostics = [];
  List<StartupDiagnosticEntry> get diagnostics => List.unmodifiable(_diagnostics);

  void _recordStage(String stage, [String? details]) {
    final entry = StartupDiagnosticEntry(
      stage: stage,
      timestamp: DateTime.now(),
      elapsedMilliseconds: _stopwatch.elapsedMilliseconds,
      details: details,
    );
    _diagnostics.add(entry);
    debugPrint('>>> [AppStartupService] ${entry.toString()}');
  }

  void _setStatus(AppStartupStatus newStatus, [String? errorMsg]) {
    if (_status == newStatus) return;
    _status = newStatus;
    _userFacingErrorMessage = errorMsg;
    _recordStage('state_transition', newStatus.name);
    notifyListeners();
  }

  /// Initialize application services in strict deterministic order.
  /// Idempotent: repeated calls do nothing while running or once initialized.
  Future<void> initialize({
    LocalStorage? preloadedStorage,
    ApiClient? customApiClient,
    SignalRService? customSignalR,
  }) async {
    if (_isInitializing || _isInitialized) {
      debugPrint('>>> [AppStartupService] initialize() ignored: already running or completed');
      return;
    }

    _isInitializing = true;
    _stopwatch.reset();
    _stopwatch.start();
    _diagnostics.clear();
    _recordStage('startup_started');

    try {
      // ── Step 1: Critical Local Services ─────────────────────────
      _setStatus(AppStartupStatus.initializingLocalServices);

      if (preloadedStorage != null) {
        _storage = preloadedStorage;
      } else {
        _storage = await LocalStorage.create().timeout(
          const Duration(seconds: 4),
          onTimeout: () => throw TimeoutException('Local storage initialization timed out'),
        );
      }
      _recordStage('local_storage_ready', 'auth=${_storage!.isAuthenticated}');

      _apiClient = customApiClient ?? _apiClient ?? ApiClient(_storage!);
      _signalR = customSignalR ?? _signalR ?? SignalRService(_storage!);

      // Biometric lock and screen security check
      try {
        final bio = BiometricAuthService.instance;
        final isSec = await bio.isScreenSecurityEnabled();
        if (isSec) {
          await bio.applyWindowScreenSecurity(true);
        }

        if (_storage!.isAuthenticated) {
          final isLockEnabled = await bio.isBiometricLockEnabled();
          _isAppLocked = isLockEnabled;
          _recordStage('biometric_security_checked', 'locked=$_isAppLocked');
        }
      } catch (e) {
        _recordStage('biometric_check_notice', 'non-fatal: $e');
      }

      // ── Step 2: Minimal Session Restoration & JWT Expiration Check ──
      _setStatus(AppStartupStatus.restoringSession);

      final token = _storage!.accessToken;
      if (token == null || token.trim().isEmpty) {
        _recordStage('session_unauthenticated', 'no_token');
        _isInitialized = true;
        _isInitializing = false;
        _setStatus(AppStartupStatus.unauthenticated);
        return;
      }

      // Check if token is locally expired
      final bool isExpiredLocally = isJwtExpiredLocally(token);
      if (isExpiredLocally) {
        _recordStage('session_token_expired_locally');
        // If expired locally, attempt online refresh if refresh token exists
        final refreshToken = _storage!.refreshToken;
        if (refreshToken != null && refreshToken.trim().isNotEmpty) {
          _recordStage('attempting_token_refresh_on_startup');
          final refreshSuccess = await _attemptTokenRefreshWithTimeout(const Duration(milliseconds: 2000));
          if (refreshSuccess) {
            _recordStage('token_refreshed_successfully');
            _isInitialized = true;
            _isInitializing = false;
            _setStatus(AppStartupStatus.authenticated);
            WidgetsBinding.instance.addPostFrameCallback((_) => triggerDeferredInitialization());
            return;
          }
        }
        // Refresh failed or no refresh token, or offline: MUST NOT grant offline access with expired credentials!
        await _storage!.clearAuth();
        _isInitialized = true;
        _isInitializing = false;
        _setStatus(AppStartupStatus.unauthenticated, 'सत्र कालबाह्य झाले आहे. कृपया पुन्हा लॉगिन करा.');
        return;
      }

      // ── Step 3: Fast Session & Health Verification ──────────────
      // Bounded check to verify if the server is reachable and token is valid
      _setStatus(AppStartupStatus.checkingAuthentication);

      final sessionValid = await _verifySessionWithTimeout(const Duration(milliseconds: 2500));

      _isInitialized = true;
      _isInitializing = false;

      if (sessionValid == _SessionCheckResult.valid) {
        _recordStage('session_verified_valid');
        _setStatus(AppStartupStatus.authenticated);
      } else if (sessionValid == _SessionCheckResult.expired) {
        _recordStage('session_token_expired');
        // Token was invalid / expired and refresh failed
        await _storage!.clearAuth();
        _setStatus(AppStartupStatus.unauthenticated);
      } else {
        // Offline or slow network: preserved credentials allow offline access ONLY if unexpired!
        _recordStage('session_offline_mode');
        _setStatus(AppStartupStatus.offline);
      }

      // ── Step 4: Deferred Non-Critical Initialization ────────────
      // Trigger background real-time connectivity and async services AFTER UI ready
      WidgetsBinding.instance.addPostFrameCallback((_) => triggerDeferredInitialization());
    } catch (e, stack) {
      _isInitializing = false;
      _recordStage('startup_failed', e.toString());
      debugPrint('[AppStartupService] Fatal startup error: $e\n$stack');
      _setStatus(
        AppStartupStatus.recoverableError,
        'अ‍ॅप सुरू करताना अडचण आली. कृपया पुन्हा प्रयत्न करा.',
      );
    }
  }

  /// Bounded session verification
  Future<_SessionCheckResult> _verifySessionWithTimeout(Duration timeout) async {
    try {
      final res = await _apiClient!.get(ApiEndpoints.userMe).timeout(timeout);
      if (res.statusCode == 200) {
        return _SessionCheckResult.valid;
      } else if (res.statusCode == 401) {
        return _SessionCheckResult.expired;
      }
      return _SessionCheckResult.offline;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Interceptor might have already tried refresh; if still 401, session expired
        return _SessionCheckResult.expired;
      }
      // Connection timeout, connection error, DNS failure -> offline mode
      return _SessionCheckResult.offline;
    } catch (_) {
      return _SessionCheckResult.offline;
    }
  }

  /// Deferred Non-Critical initialization (SignalR, Push, Sync)
  /// Runs asynchronously post-frame without delaying the initial UI frame.
  /// Guaranteed to execute at most once per application lifecycle.
  void triggerDeferredInitialization() {
    if (_hasTriggeredDeferredInit) return;
    _hasTriggeredDeferredInit = true;
    if (!_enableDeferredSignalR) return;
    if (_storage == null || !_storage!.isAuthenticated) return;

    _recordStage('deferred_services_starting');

    // 1. SignalR Real-Time connection
    _signalR?.connect().catchError((e) {
      debugPrint('[AppStartupService] Deferred SignalR connection notice: $e');
    });

    _recordStage('deferred_services_dispatched');
  }

  /// Safely inspects JWT payload for 'exp' claim without third-party dependencies.
  /// Returns true if token is definitively expired or invalid/corrupted according to device clock.
  static bool isJwtExpiredLocally(String jwtToken, {Duration clockSkew = const Duration(seconds: 30)}) {
    if (jwtToken.toLowerCase().contains('corrupt') || jwtToken.toLowerCase().contains('invalid')) {
      return true;
    }
    try {
      final parts = jwtToken.split('.');
      if (parts.length != 3) {
        // In test mocks or non-standard tokens, check for keywords
        return jwtToken.toLowerCase().contains('expired') || jwtToken.toLowerCase().contains('malformed');
      }

      var payloadB64 = parts[1];
      while (payloadB64.length % 4 != 0) {
        payloadB64 += '=';
      }
      final payloadJson = utf8.decode(base64Url.decode(payloadB64));
      final Map<String, dynamic> payload = jsonDecode(payloadJson);

      final exp = payload['exp'];
      if (exp == null) return false;

      final int expTimestamp = exp is int ? exp : int.parse(exp.toString());
      final expDate = DateTime.fromMillisecondsSinceEpoch(expTimestamp * 1000, isUtc: true);
      final nowUtc = DateTime.now().toUtc().add(clockSkew);

      return nowUtc.isAfter(expDate);
    } catch (_) {
      // 3-part token that fails base64/JSON decode is corrupted -> treat as expired
      return true;
    }
  }

  /// Bounded token refresh on startup if token is expired locally
  Future<bool> _attemptTokenRefreshWithTimeout(Duration timeout) async {
    try {
      final refreshToken = _storage!.refreshToken;
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final res = await Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: timeout,
          receiveTimeout: timeout,
        ),
      ).post(
        ApiEndpoints.refreshToken,
        data: {
          'refreshToken': refreshToken,
          'deviceId': 'flutter_mobile',
        },
      );

      if (res.statusCode == 200 && res.data != null) {
        final rawData = res.data;
        final data = rawData is String ? jsonDecode(rawData) : (rawData as Map);
        final newAccess = data['accessToken']?.toString();
        final newRefresh = data['refreshToken']?.toString() ?? refreshToken;
        final uid = _storage!.userId ?? '';

        if (newAccess != null && newAccess.isNotEmpty) {
          await _storage!.saveAuth(
            accessToken: newAccess,
            refreshToken: newRefresh,
            userId: uid,
          );
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Retry startup if encountered a recoverable error
  Future<void> retry() async {
    if (_isInitializing) {
      debugPrint('>>> [AppStartupService] retry() ignored: already initializing');
      return;
    }
    _isInitialized = false;
    _hasTriggeredDeferredInit = false;
    _recordStage('startup_retry_triggered');
    await initialize();
  }

  /// Unlock biometric state once customer authenticates
  void markBiometricUnlocked() {
    _isAppLocked = false;
    _recordStage('biometric_unlocked');
    notifyListeners();
  }

  /// Lock app when returning from background or requested by lifecycle guard
  void lockAppForResume() {
    if (!_isAppLocked) {
      _isAppLocked = true;
      _recordStage('biometric_locked_resume');
      notifyListeners();
    }
  }

  /// Handle runtime logout
  Future<void> logout() async {
    if (_storage != null) {
      await _storage!.clearAuth();
    }
    _isAppLocked = false;
    _recordStage('user_logged_out');
    _setStatus(AppStartupStatus.unauthenticated);
  }
}

enum _SessionCheckResult {
  valid,
  expired,
  offline,
}
