import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/auth_notifier.dart';
import 'phone_login_screen.dart';

/// WhatsApp-authentic Welcome Screen
class WhatsAppWelcomeScreen extends StatelessWidget {
  const WhatsAppWelcomeScreen({super.key});

  void _showLanguageBottomSheet(BuildContext context, AuthNotifier auth) {
    final currentLang = auth.currentLanguage;
    final isMr = currentLang == 'mr';
    final languages = [
      {'code': 'en', 'name': 'English', 'native': isMr ? 'इंग्रजी' : 'English'},
      {'code': 'mr', 'name': 'मराठी', 'native': isMr ? 'महाराष्ट्र' : 'Marathi'},
      {'code': 'hi', 'name': 'हिंदी', 'native': isMr ? 'भारत' : 'Hindi'},
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  isMr ? 'अ‍ॅपची भाषा निवडा' : 'Select app language',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Divider(),
                ...languages.map((lang) {
                  return RadioListTile<String>(
                    value: lang['code']!,
                    groupValue: currentLang,
                    activeColor: const Color(0xFF008069),
                    title: Text(
                      lang['name']!,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    subtitle: Text(lang['native']!, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                    onChanged: (val) {
                      if (val != null) {
                        auth.setLanguage(val);
                        Navigator.pop(ctx);
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;

    final welcomeTitle = lang == 'mr'
        ? 'बजबळकर रोपवाटिका मध्ये आपले स्वागत आहे'
        : (lang == 'hi' ? 'बजबळकर रोपवाटिका में आपका स्वागत है' : 'Welcome to Bajbalkar Ropvatika');

    final agreeAndContinue = lang == 'mr'
        ? 'स्वीकारा आणि पुढे जा'
        : (lang == 'hi' ? 'स्वीकारें और आगे बढ़ें' : 'Agree and continue');

    final currentLangLabel = lang == 'mr'
        ? 'मराठी'
        : (lang == 'hi' ? 'हिंदी' : 'English');

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Title
              Text(
                welcomeTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.5,
                ),
              ),

              const Spacer(),

              // Circular WhatsApp Illustration / Brand Logo
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE8F5E9),
                      border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.3), width: 2),
                    ),
                  ),
                  ClipOval(
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      width: 160,
                      height: 160,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 160,
                        height: 160,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF008069),
                        ),
                        child: const Icon(
                          Icons.eco_rounded,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Text(
                lang == 'mr'
                    ? 'अधिकृत शेतकरी व रोपवाटिका डिजिटल प्लॅटफॉर्म'
                    : 'Official Farmer & Nursery Digital Platform',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F5A2B),
                ),
              ),

              const Spacer(),

              // Terms and Privacy explanation
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                    children: lang == 'mr'
                        ? const [
                            TextSpan(text: 'आमचे '),
                            TextSpan(
                              text: 'गोपनीयता धोरण',
                              style: TextStyle(color: Color(0xFF0C42F5), fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: ' वाचा. सेवेच्या अटी स्वीकारण्यासाठी '),
                            TextSpan(
                              text: '"स्वीकारा आणि पुढे जा"',
                              style: TextStyle(color: Color(0xFF0C42F5), fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: ' वर टॅप करा.'),
                          ]
                        : const [
                            TextSpan(text: 'Read our '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: TextStyle(color: Color(0xFF0C42F5), fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: '. Tap "Agree and continue" to accept the '),
                            TextSpan(
                              text: 'Terms of Service',
                              style: TextStyle(color: Color(0xFF0C42F5), fontWeight: FontWeight.w600),
                            ),
                            TextSpan(text: '.'),
                          ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Language Selector Button Pill
              InkWell(
                onTap: () => _showLanguageBottomSheet(context, auth),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.language_rounded, size: 18, color: Color(0xFF008069)),
                      const SizedBox(width: 8),
                      Text(
                        currentLangLabel,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF008069)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Agree & Continue CTA
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: Text(
                    agreeAndContinue,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.2),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Brand footer
              const Text(
                'from',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              const Text(
                'BAJBALKAR ROPVATIKA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  color: Color(0xFF008069),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
