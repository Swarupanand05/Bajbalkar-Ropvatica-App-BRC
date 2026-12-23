import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/consultant_colors.dart';
import '../state/auth_notifier.dart';
import 'otp_verification_screen.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthNotifier>();
    final ok = await auth.sendOtp(_phoneCtrl.text.trim());
    if (mounted && ok) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OtpVerificationScreen(phone: _phoneCtrl.text.trim())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // Header with App Logo
                Center(
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: ConsultantColors.primary,
                          child: const Icon(Icons.support_agent_rounded, color: Colors.white, size: 36),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text(
                    'बजबळकर रोपवाटिका',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ConsultantColors.primary),
                  ),
                ),
                const Center(
                  child: Text(
                    '& कन्सल्टन्सी · कृषी सल्लागार',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: ConsultantColors.textSecondary),
                  ),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'नोंदणीकृत मोबाईल नंबर प्रविष्ट करा',
                    style: TextStyle(fontSize: 13, color: ConsultantColors.textMuted),
                  ),
                ),
                const SizedBox(height: 28),

                // Phone field
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1),
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    hintText: '9876543210',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('+91', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: ConsultantColors.primary)),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: ConsultantColors.primary, width: 2),
                    ),
                    filled: true,
                    fillColor: ConsultantColors.backgroundLight,
                  ),
                  validator: (v) {
                    if (v == null || v.length != 10 || !RegExp(r'^\d{10}$').hasMatch(v)) {
                      return 'Enter a valid 10-digit mobile number';
                    }
                    return null;
                  },
                ),

                if (auth.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(auth.errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],

                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ConsultantColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: auth.isLoading ? null : _sendOtp,
                    child: auth.isLoading
                        ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        : const Text('Send OTP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),

                const Spacer(),
                Center(
                  child: Text(
                    'Ropvatika · Agronomist Network v1.0',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
