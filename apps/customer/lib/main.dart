import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/local_storage.dart';
import 'core/network/api_client.dart';
import 'core/services/signalr_service.dart';
import 'core/services/app_startup_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/state/auth_notifier.dart';
import 'features/chat/state/chat_notifier.dart';
import 'features/advisory/state/advisory_notifier.dart';
import 'features/groups/state/group_notifier.dart';
import 'features/channels/state/channel_notifier.dart';
import 'features/calling/state/call_notifier.dart';
import 'features/updates/state/status_notifier.dart';
import 'features/profile/state/farmer_notifier.dart';
import 'features/devices/state/device_notifier.dart';
import 'features/auth/screens/whatsapp_welcome_screen.dart';
import 'features/home/screens/main_navigation_screen.dart';
import 'features/auth/screens/app_splash_screen.dart';
import 'features/auth/screens/biometric_lock_screen.dart';
import 'core/services/biometric_auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('>>> [main] 1. WidgetsFlutterBinding initialized');

  try {
    await Firebase.initializeApp();
    debugPrint('>>> [main] 2. Firebase Initialized successfully');
  } catch (e) {
    debugPrint('>>> [main] 2. Firebase Init notice: $e');
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] Caught framework error: ${details.exception}');
  };

  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    debugPrint('[PlatformDispatcher] Caught root error: $error\n$stack');
    return true; // Handled, prevents app from freezing or aborting
  };

  debugPrint('>>> [main] 3. Initializing LocalStorage...');
  final storage = await LocalStorage.create();
  debugPrint('>>> [main] 4. LocalStorage ready, isAuthenticated=${storage.isAuthenticated}');

  final apiClient = ApiClient(storage);
  final signalR = SignalRService(storage);

  // Authoritative Startup Controller (Phase 2)
  final startupService = AppStartupService.instance;
  // Non-blocking initialization - UI is not blocked on network/SignalR
  unawaited(startupService.initialize(
    preloadedStorage: storage,
    customApiClient: apiClient,
    customSignalR: signalR,
  ));

  debugPrint('>>> [main] 5. Calling runApp()...');
  runApp(BajbalkarRoot(
    storage: storage,
    apiClient: apiClient,
    signalR: signalR,
    startupService: startupService,
  ));
  debugPrint('>>> [main] 6. runApp() called successfully');
}

class BajbalkarRoot extends StatelessWidget {
  final LocalStorage storage;
  final ApiClient apiClient;
  final SignalRService signalR;
  final AppStartupService startupService;

  const BajbalkarRoot({
    super.key,
    required this.storage,
    required this.apiClient,
    required this.signalR,
    required this.startupService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: startupService),
        ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
        ChangeNotifierProvider(create: (_) => ChatNotifier(apiClient: apiClient, signalR: signalR, storage: storage)),
        ChangeNotifierProvider(create: (_) => AdvisoryNotifier(apiClient: apiClient)),
        ChangeNotifierProvider(create: (_) => GroupNotifier(apiClient: apiClient, signalR: signalR)),
        ChangeNotifierProvider(create: (_) => ChannelNotifier(apiClient: apiClient)),
        ChangeNotifierProvider(create: (_) => CallNotifier(apiClient: apiClient, signalR: signalR)),
        ChangeNotifierProvider(create: (_) => StatusNotifier(apiClient: apiClient, storage: storage)),
        ChangeNotifierProvider(create: (_) => FarmerNotifier(apiClient: apiClient)),
        ChangeNotifierProvider(create: (_) => DeviceNotifier(apiClient: apiClient)),
      ],
      child: BajbalkarApp(
        storage: storage,
        startupService: startupService,
      ),
    );
  }
}

class BajbalkarApp extends StatefulWidget {
  final LocalStorage storage;
  final AppStartupService startupService;

  const BajbalkarApp({
    super.key,
    required this.storage,
    required this.startupService,
  });

  @override
  State<BajbalkarApp> createState() => _BajbalkarAppState();
}

class _BajbalkarAppState extends State<BajbalkarApp> with WidgetsBindingObserver {
  late bool _isAppLocked;

  @override
  void initState() {
    super.initState();
    _isAppLocked = widget.startupService.isAppLocked;
    WidgetsBinding.instance.addObserver(this);
    _applyScreenSecurity();
  }

  Future<void> _applyScreenSecurity() async {
    try {
      final bio = BiometricAuthService.instance;
      final isSec = await bio.isScreenSecurityEnabled();
      if (isSec) {
        await bio.applyWindowScreenSecurity(true);
      }
    } catch (e) {
      debugPrint('[ScreenSecurity] Error: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bio = BiometricAuthService.instance;
    if (state == AppLifecycleState.paused) {
      bio.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _checkResumeLockStatus();
    }
  }

  Future<void> _checkResumeLockStatus() async {
    try {
      final bio = BiometricAuthService.instance;
      if (widget.storage.isAuthenticated) {
        final shouldPrompt = await bio.shouldPromptBiometricOnResume();
        if (shouldPrompt && mounted) {
          setState(() {
            _isAppLocked = true;
            widget.startupService.lockAppForResume();
          });
        }
      }
    } catch (e) {
      debugPrint('[ResumeLockStatus] Error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final currentLang = auth.currentLanguage;

    return MaterialApp(
      title: 'Bajbalkar Nursery & Consultancy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      locale: Locale(currentLang),
      home: AppSplashScreen(
        storage: widget.storage,
        startupService: widget.startupService,
        onFinished: null,
      ),
      routes: {
        '/welcome': (_) => const WhatsAppWelcomeScreen(),
        '/home': (_) => (widget.startupService.isAppLocked || _isAppLocked)
            ? BiometricLockScreen(
                onUnlocked: () {
                  setState(() => _isAppLocked = false);
                  widget.startupService.markBiometricUnlocked();
                },
              )
            : const MainNavigationScreen(),
      },
    );
  }
}
