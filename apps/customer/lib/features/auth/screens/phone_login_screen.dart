import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/auth_notifier.dart';
import 'otp_verification_screen.dart';
import 'companion_qr_screen.dart';

/// WhatsApp-authentic Phone Number Verification Screen with multi-options
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  String _selectedCountry = 'India';
  String _countryCode = '+91';

  final List<Map<String, String>> _countries = [
    {'name': 'India', 'code': '+91', 'flag': '🇮🇳'},
    {'name': 'United States', 'code': '+1', 'flag': '🇺🇸'},
    {'name': 'United Kingdom', 'code': '+44', 'flag': '🇬🇧'},
    {'name': 'United Arab Emirates', 'code': '+971', 'flag': '🇦🇪'},
    {'name': 'Saudi Arabia', 'code': '+966', 'flag': '🇸🇦'},
    {'name': 'Singapore', 'code': '+65', 'flag': '🇸🇬'},
  ];

  void _showCountryPicker() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                isMr ? 'देश निवडा' : 'Choose a country',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  itemCount: _countries.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final c = _countries[idx];
                    final isSelected = c['name'] == _selectedCountry;
                    final displayName = isMr && c['name'] == 'India' ? 'भारत' : c['name']!;
                    return ListTile(
                      leading: Text(c['flag']!, style: const TextStyle(fontSize: 22)),
                      title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: Text(
                        c['code']!,
                        style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.bold),
                      ),
                      selected: isSelected,
                      onTap: () {
                        setState(() {
                          _selectedCountry = c['name']!;
                          _countryCode = c['code']!;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showHelpMenu() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'मदत व पडताळणी' : 'Help & Verification'),
        content: Text(
          isMr
              ? 'जर तुम्हाला SMS OTP मिळाला नाही, तर तुमच्या मोबाइल नेटवर्कची खात्री करा. मदतीसाठी ९७६५७९७७८२ वर कॉल करा.'
              : 'If you do not receive an SMS OTP, ensure your mobile carrier has active network coverage. For support, call 9765797782.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'ठीक आहे' : 'OK', style: const TextStyle(color: Color(0xFF008069))),
          ),
        ],
      ),
    );
  }

  void _showCompanionLinkDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CompanionQrScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;
    final isMr = lang == 'mr';

    final enterPhoneTitle = isMr
        ? 'तुमचा फोन नंबर टाका'
        : (lang == 'hi' ? 'अपना फ़ोन नंबर दर्ज करें' : 'Enter your phone number');

    final nextButtonText = isMr
        ? 'पुढे जा'
        : (lang == 'hi' ? 'आगे बढ़ें' : 'Next');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          enterPhoneTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
            onSelected: (val) {
              if (val == 'help') _showHelpMenu();
              if (val == 'link') _showCompanionLinkDialog();
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'link',
                child: Text(isMr ? 'दुसरे डिव्हाइस म्हणून जोडा' : 'Link as companion device'),
              ),
              PopupMenuItem(
                value: 'help',
                child: Text(isMr ? 'मदत' : 'Help'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 12.0),
          child: Column(
            children: [
              // Description
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(fontSize: 14, color: Color(0xFF475569), height: 1.4),
                  children: [
                    TextSpan(
                      text: isMr
                          ? 'बजबळकर रोपवाटिका तुमच्या फोन नंबरची पडताळणी करेल. SMS चे सामान्य शुल्क लागू शकते. '
                          : 'Bajbalkar Nursery will need to verify your phone number. Carrier SMS charges may apply. ',
                    ),
                    TextSpan(
                      text: isMr ? 'माझा नंबर कोणता आहे?' : "What's my number?",
                      style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Country Picker Dropdown
              InkWell(
                onTap: _showCountryPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFF008069), width: 1.5)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(),
                      Text(
                        isMr && _selectedCountry == 'India' ? 'भारत' : _selectedCountry,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1E293B)),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_drop_down, color: Color(0xFF008069)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Phone Number Input Row
              Row(
                children: [
                  // Country Code
                  Container(
                    width: 70,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFF008069), width: 1.5)),
                    ),
                    child: Center(
                      child: Text(
                        _countryCode,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Mobile Number
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0xFF008069), width: 1.5)),
                      ),
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        style: const TextStyle(fontSize: 17, letterSpacing: 1.5, fontWeight: FontWeight.w500),
                        decoration: InputDecoration(
                          hintText: isMr ? 'फोन नंबर' : 'phone number',
                          hintStyle: const TextStyle(color: Color(0xFF94A3B8), letterSpacing: 0),
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Companion Device QR Option
              InkWell(
                onTap: _showCompanionLinkDialog,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.qr_code_2_rounded, color: Color(0xFF008069), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        isMr ? 'QR कोडने जोडा' : 'Link with QR code',
                        style: const TextStyle(
                          color: Color(0xFF008069),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // Secure connection security reminder
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xFF94A3B8)),
                  const SizedBox(width: 6),
                  Text(
                    isMr ? 'सुरक्षित व एन्क्रिप्टेड' : 'Secure & Encrypted',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (auth.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    auth.errorMessage!,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),

              // Next CTA
              SizedBox(
                width: 140,
                height: 44,
                child: ElevatedButton(
                  onPressed: !auth.isLoading
                      ? () async {
                          final phone = _phoneController.text.trim();
                          if (phone.length == 10) {
                            final success = await auth.sendOtp(phone);
                            if (!mounted) return;
                            if (success) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OtpVerificationScreen(phoneNumber: phone),
                                ),
                              );
                            }
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isMr ? 'कृपया योग्य १० अंकी मोबाईल नंबर टाका' : 'Please enter a valid 10-digit phone number',
                                ),
                              ),
                            );
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                  child: auth.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          nextButtonText,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
