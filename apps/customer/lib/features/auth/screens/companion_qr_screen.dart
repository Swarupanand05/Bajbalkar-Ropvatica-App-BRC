import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/auth_notifier.dart';
import '../../home/screens/main_navigation_screen.dart';

/// WhatsApp Companion Device QR Code Display Screen
class CompanionQrScreen extends StatefulWidget {
  const CompanionQrScreen({super.key});

  @override
  State<CompanionQrScreen> createState() => _CompanionQrScreenState();
}

class _CompanionQrScreenState extends State<CompanionQrScreen> {
  int _countdown = 60;
  Timer? _timer;
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _countdown = 60;
      _isExpired = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        t.cancel();
        setState(() => _isExpired = true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _simulateSyncAndLogin() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
        content: Row(
          children: [
            CircularProgressIndicator(color: Color(0xFF008069)),
            SizedBox(width: 20),
            Expanded(child: Text('Syncing chats and media from primary device...')),
          ],
        ),
      ),
    );

    final auth = context.read<AuthNotifier>();
    await auth.sendOtp('9168531107');
    await Future.delayed(const Duration(seconds: 1));
    await auth.verifyOtp('704182');

    if (mounted) {
      Navigator.pop(context); // close loading
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isMr ? 'सहयोगी डिव्हाइस म्हणून जोडा' : 'Link as companion device',
          style: const TextStyle(color: Color(0xFF1E293B), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                isMr ? 'आपले BRC खाते जोडण्यासाठी हा कोड स्कॅन करा' : 'Scan this code to link your BRC Account',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 8),
              Text(
                isMr
                    ? 'आपल्या मुख्य फोनवर BRC अ‍ॅप उघडा आणि हे डिव्हाइस जोडण्यासाठी हा QR कोड स्कॅन करा.'
                    : 'Open BRC App on your primary phone and scan this code to link this device seamlessly.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
              ),

              const SizedBox(height: 24),

              // QR Code Card
              GestureDetector(
                onTap: _isExpired ? _startTimer : _simulateSyncAndLogin,
                child: Container(
                  width: 250,
                  height: 250,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // QR Pattern Graphic
                      CustomPaint(
                        size: const Size(200, 200),
                        painter: _QrPainter(),
                      ),

                      // Center BRC Logo
                      Container(
                        width: 44,
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF008069), width: 2),
                        ),
                        child: const Icon(Icons.eco_rounded, color: Color(0xFF008069), size: 24),
                      ),

                      // Expired Overlay
                      if (_isExpired)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.refresh_rounded, color: Colors.white, size: 40),
                              const SizedBox(height: 8),
                              Text(
                                isMr ? 'QR कोड कालबाह्य झाला\nपुन्हा लोड करण्यासाठी टॅप करा' : 'QR code expired\nTap to reload',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Countdown / Tap to Simulate Indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.timer_outlined, size: 16, color: _isExpired ? Colors.red : const Color(0xFF008069)),
                  const SizedBox(width: 6),
                  Text(
                    _isExpired
                        ? (isMr ? 'कोड कालबाह्य झाला' : 'Code expired')
                        : (isMr ? 'कोड $_countdown सेकंदात कालबाह्य होईल' : 'Code expires in ${_countdown}s'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _isExpired ? Colors.red : const Color(0xFF008069),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Step-by-Step WhatsApp Instructions
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMr ? 'हे डिव्हाइस कसे जोडायचे:' : 'How to link this device:',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 12),
                    _buildStepRow('1', isMr ? 'आपल्या मुख्य फोनवर BRC अ‍ॅप उघडा.' : 'Open BRC App on your primary phone.'),
                    const SizedBox(height: 10),
                    _buildStepRow('2', isMr ? 'मेनू (⋮) किंवा सेटिंग्जवर टॅप करून "जोडलेली उपकरणे" निवडा.' : 'Tap Menu (⋮) on Android or Settings on iPhone and select Linked Devices.'),
                    const SizedBox(height: 10),
                    _buildStepRow('3', isMr ? '"डिव्हाइस जोडा" वर टॅप करा.' : 'Tap "Link a device".'),
                    const SizedBox(height: 10),
                    _buildStepRow('4', isMr ? 'हा कोड स्कॅन करण्यासाठी तुमचा फोन या स्क्रीनकडे धरा.' : 'Point your phone to this screen to capture the code.'),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Alternative: Link with phone number
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  isMr ? 'फोन नंबरने लॉगिन करा' : 'Link with phone number instead',
                  style: const TextStyle(
                    color: Color(0xFF008069),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow(String stepNum, String instruction) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFF008069),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              stepNum,
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            instruction,
            style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.3),
          ),
        ),
      ],
    );
  }
}

/// Custom painter to generate realistic high-resolution QR matrix pattern
class _QrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.fill;

    // Corner Finder Patterns
    _drawFinderPattern(canvas, 10, 10, 48, paint);
    _drawFinderPattern(canvas, size.width - 58, 10, 48, paint);
    _drawFinderPattern(canvas, 10, size.height - 58, 48, paint);

    // Data matrix dots simulation
    const cellSize = 7.0;
    for (double x = 10; x < size.width - 10; x += cellSize) {
      for (double y = 10; y < size.height - 10; y += cellSize) {
        // Skip corner finder zones
        final inTopLeft = x < 65 && y < 65;
        final inTopRight = x > size.width - 65 && y < 65;
        final inBottomLeft = x < 65 && y > size.height - 65;
        final inCenterLogo = (x > size.width / 2 - 28 && x < size.width / 2 + 28) &&
            (y > size.height / 2 - 28 && y < size.height / 2 + 28);

        if (!inTopLeft && !inTopRight && !inBottomLeft && !inCenterLogo) {
          final isBitSet = ((x * 13 + y * 7 + (x / 5) * (y / 5)).toInt() % 3 == 0);
          if (isBitSet) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, cellSize - 1.5, cellSize - 1.5),
                const Radius.circular(1.5),
              ),
              paint,
            );
          }
        }
      }
    }
  }

  void _drawFinderPattern(Canvas canvas, double x, double y, double size, Paint paint) {
    final strokePaint = Paint()
      ..color = const Color(0xFF008069)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    // Outer Box
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, size, size), const Radius.circular(8)),
      strokePaint,
    );

    // Inner Dot
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 14, y + 14, size - 28, size - 28),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF008069),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
