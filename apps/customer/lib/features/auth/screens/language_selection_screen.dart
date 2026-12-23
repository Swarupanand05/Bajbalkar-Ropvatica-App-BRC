import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../state/auth_notifier.dart';
import 'whatsapp_welcome_screen.dart';

class LanguageSelectionScreen extends StatelessWidget {
  final bool isFromSettings;

  const LanguageSelectionScreen({
    super.key,
    this.isFromSettings = false,
  });

  @override
  Widget build(BuildContext context) {
    final authNotifier = context.read<AuthNotifier>();
    final currentLang = authNotifier.currentLanguage;

    final isMr = currentLang == 'mr';

    final languages = [
      {'code': 'en', 'name': 'English', 'subtitle': isMr ? 'इंग्रजी' : 'English'},
      {'code': 'mr', 'name': 'मराठी', 'subtitle': isMr ? 'मराठी' : 'Marathi'},
      {'code': 'hi', 'name': 'हिंदी', 'subtitle': isMr ? 'हिंदी' : 'Hindi'},
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: isFromSettings
          ? AppBar(
              title: Text(
                isMr ? 'अ‍ॅपची भाषा' : 'App language',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              backgroundColor: const Color(0xFF008069),
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!isFromSettings) ...[
                const SizedBox(height: 16),
                // App Logo
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFFFFC107),
                        child: const Icon(
                          Icons.eco_rounded,
                          size: 72,
                          color: Color(0xFF0F5A2B),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'बजबळकर रोपवाटिका',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB71C1C),
                    letterSpacing: 0.3,
                  ),
                ),
                const Text(
                  '& कन्सल्टन्सी',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFC107).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFFC107)),
                  ),
                  child: const Text(
                    'एक विश्वासाचे ठिकाण',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF8D6E63),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '📞 9765797782 | 9673747158',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              Text(
                isMr ? 'आपली पसंतीची भाषा निवडा' : 'Select Your Preferred Language',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondaryLight,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: languages.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final lang = languages[index];
                    final isSelected = lang['code'] == currentLang;

                    return InkWell(
                      onTap: () {
                        authNotifier.setLanguage(lang['code']!);

                        if (isFromSettings || authNotifier.isAuthenticated) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(lang['code'] == 'mr' ? 'भाषा बदलली: मराठी' : 'Language updated: ${lang['name']}'),
                              duration: const Duration(seconds: 2),
                              backgroundColor: const Color(0xFF008069),
                            ),
                          );
                        } else {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const WhatsAppWelcomeScreen()),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected ? const Color(0xFF008069) : AppColors.primary.withValues(alpha: 0.3),
                            width: isSelected ? 2.0 : 1.5,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // ignore: deprecated_member_use
                            Radio<String>(value: lang['code']!,
                              // ignore: deprecated_member_use
                              groupValue: currentLang,
                              activeColor: const Color(0xFF008069),
                              // ignore: deprecated_member_use
                              onChanged: (val) {
                                if (val != null) {
                                  authNotifier.setLanguage(val);
                                  if (isFromSettings || authNotifier.isAuthenticated) {
                                    Navigator.pop(context);
                                  } else {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(builder: (_) => const WhatsAppWelcomeScreen()),
                                    );
                                  }
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang['name']!,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    color: isSelected ? const Color(0xFF008069) : AppColors.textPrimaryLight,
                                  ),
                                ),
                                Text(
                                  lang['subtitle']!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondaryLight,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            if (isSelected)
                              const Icon(Icons.check_circle_rounded, color: Color(0xFF008069))
                            else
                              const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF94A3B8)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
