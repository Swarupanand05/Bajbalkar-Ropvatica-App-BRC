import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/app_startup_service.dart';
import '../../../core/services/local_storage.dart';

/// WhatsApp / Kisan-Agri authentic Splash Screen (Phase 2 & 3)
/// Controlled authoritatively by AppStartupService with zero arbitrary timers.
class AppSplashScreen extends StatefulWidget {
  final LocalStorage? storage;
  final VoidCallback? onFinished;
  final AppStartupService? startupService;

  const AppSplashScreen({
    super.key,
    this.storage,
    this.onFinished,
    this.startupService,
  });

  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late final AppStartupService _startup;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _startup = widget.startupService ?? AppStartupService.instance;
    _startup.addListener(_handleStartupStateChange);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.linear),
    );

    _animController.forward();

    // Trigger startup initialization if not already underway
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_startup.isInitialized) {
        _startup.initialize(preloadedStorage: widget.storage);
      } else {
        _handleStartupStateChange();
      }
    });
  }

  void _handleStartupStateChange() {
    if (!mounted || _hasNavigated) return;

    final status = _startup.status;
    debugPrint('>>> [AppSplashScreen] State update: $status, mounted=$mounted');

    switch (status) {
      case AppStartupStatus.authenticated:
      case AppStartupStatus.offline:
        _triggerNavigation('/home');
        break;

      case AppStartupStatus.unauthenticated:
        _triggerNavigation('/welcome');
        break;

      case AppStartupStatus.recoverableError:
        // Update state to render the recoverable error action card
        if (mounted) setState(() {});
        break;

      case AppStartupStatus.coldStart:
      case AppStartupStatus.initializingLocalServices:
      case AppStartupStatus.restoringSession:
      case AppStartupStatus.checkingAuthentication:
        // Still loading, splash animation continues
        break;
    }
  }

  void _triggerNavigation(String targetRoute) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    if (widget.onFinished != null) {
      widget.onFinished!();
      return;
    }

    try {
      Navigator.of(context).pushReplacementNamed(targetRoute);
    } catch (e) {
      debugPrint('[AppSplashScreen] Navigation to $targetRoute caught: $e');
    }
  }

  @override
  void dispose() {
    _startup.removeListener(_handleStartupStateChange);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : AppColors.surfaceLight;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : const Color(0xFF0F5A2B);
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : const Color(0xFF64748B);
    final subBrandColor = isDark ? AppColors.secondary : const Color(0xFF008069);

    final status = _startup.status;
    final isError = status == AppStartupStatus.recoverableError;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 124,
                        height: 124,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark ? AppColors.surfaceDark : Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: subBrandColor.withValues(alpha: isDark ? 0.3 : 0.16),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const CircleAvatar(
                              radius: 62,
                              backgroundColor: AppColors.primary,
                              child: Icon(Icons.eco, size: 56, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'बजबळकर रोपवाटिका & कन्सल्टन्सी',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'शेतीची समृद्धी, विश्वासाची हमी',
                        style: TextStyle(
                          fontSize: 13,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (isError) ...[
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 32),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1F2C34) : const Color(0xFFFEECEC),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark ? Colors.red.shade900 : const Color(0xFFF5C6CB),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _startup.userFacingErrorMessage ??
                                    'सर्व्हरशी संपर्क होऊ शकला नाही.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.red.shade200 : const Color(0xFF721C24),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: () => _startup.retry(),
                                    icon: const Icon(Icons.refresh, size: 18),
                                    label: const Text('पुन्हा प्रयत्न करा'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () => _triggerNavigation('/welcome'),
                                    child: const Text('लॉगिन करा'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(subBrandColor),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    'from',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.textSecondaryDark : const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'BAJBALKAR AGRO',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: subBrandColor,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
