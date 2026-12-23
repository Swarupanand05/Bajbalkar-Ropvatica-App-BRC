import 'package:flutter/material.dart';
import '../../../core/constants/consultant_colors.dart';
import 'phone_login_screen.dart';

class LanguageSelectionScreen extends StatelessWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ConsultantColors.primary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
              const SizedBox(height: 24),

              // ── App Logo ────────────────────────────────────────────
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFFFC107),
                      child: const Icon(Icons.eco_rounded, size: 72, color: Color(0xFF0F5A2B)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── App Name ────────────────────────────────────────────
              const Text(
                'बजबळकर रोपवाटिका',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFC107),
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const Text(
                '& कन्सल्टन्सी',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'एक विश्वासाचे ठिकाण · Agronomist Network',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '50,000 – 70,000 शेतकरी सेवा नेटवर्क',
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
              const SizedBox(height: 44),

              // ── Language Selection ──────────────────────────────────
              const Text(
                'भाषा निवडा / Select Language',
                style: TextStyle(fontSize: 15, color: Colors.white70, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 18),

              _langButton('English', context),
              const SizedBox(height: 12),
              _langButton('मराठी (Marathi)', context),
              const SizedBox(height: 12),
              _langButton('हिंदी (Hindi)', context),

              const SizedBox(height: 32),
              const Text(
                '📞 9765797782 | 9673747158',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      ),
    ),
  );
  }

  Widget _langButton(String label, BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFFFC107), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          foregroundColor: const Color(0xFFFFC107),
        ),
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
        ),
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
