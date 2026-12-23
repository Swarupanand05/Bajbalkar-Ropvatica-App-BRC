import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../state/auth_notifier.dart';
import 'permissions_prompt_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  const OtpVerificationScreen({super.key, required this.phoneNumber});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  int _cooldownSeconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldownTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldownTimer() {
    _timer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;

    final isMr = lang == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(AppStrings.tr('verifyOtp', lang: lang), style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isMr
                    ? 'आम्ही पाठवलेला ओटीपी प्रविष्ट करा (+91 ${widget.phoneNumber})'
                    : 'Enter the OTP sent to (+91 ${widget.phoneNumber})',
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondaryLight),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                autofocus: true,
                style: const TextStyle(fontSize: 28, letterSpacing: 10, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '• • • •',
                  hintStyle: const TextStyle(color: Colors.black26, letterSpacing: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isMr ? 'OTP आला नाही का?' : "Didn't receive OTP?",
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondaryLight),
                  ),
                  TextButton(
                    onPressed: (auth.isLoading || _cooldownSeconds > 0)
                        ? null
                        : () async {
                            _otpController.clear();
                            final sent = await auth.sendOtp(widget.phoneNumber);
                            if (!mounted) return;
                            if (sent) {
                              _startCooldownTimer();
                              if (auth.lastOtp != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isMr ? 'नवीन ओटीपी पाठवला: ${auth.lastOtp}' : 'New OTP sent: ${auth.lastOtp}',
                                    ),
                                    backgroundColor: const Color(0xFF2E7D32),
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                              }
                            }
                          },
                    child: Text(
                      _cooldownSeconds > 0
                          ? (isMr ? 'पुन्हा पाठवा ($_cooldownSeconds से.)' : 'Resend (${_cooldownSeconds}s)')
                          : (isMr ? 'पुन्हा पाठवा' : 'Resend'),
                      style: TextStyle(
                        color: _cooldownSeconds > 0 ? Colors.grey : AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (auth.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    auth.errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: !auth.isLoading
                      ? () async {
                          final otp = _otpController.text.trim();
                          if (otp.length >= 4 && otp.length <= 6) {
                            final success = await auth.verifyOtp(otp);
                            if (!mounted) return;
                            if (success) {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PermissionsPromptScreen(phoneNumber: widget.phoneNumber),
                                ),
                                (route) => false,
                              );
                            }
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: auth.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(AppStrings.tr('verifyAndContinue', lang: lang), style: const TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
