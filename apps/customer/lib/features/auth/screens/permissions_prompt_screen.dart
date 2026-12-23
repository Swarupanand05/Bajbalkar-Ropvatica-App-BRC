import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/app_permissions_service.dart';
import '../../../core/services/chat_backup_service.dart';
import '../state/auth_notifier.dart';
import 'profile_setup_screen.dart';
import 'restore_backup_screen.dart';

class PermissionsPromptScreen extends StatefulWidget {
  final String phoneNumber;

  const PermissionsPromptScreen({super.key, required this.phoneNumber});

  @override
  State<PermissionsPromptScreen> createState() => _PermissionsPromptScreenState();
}

class _PermissionsPromptScreenState extends State<PermissionsPromptScreen> {
  bool _isRequesting = false;
  Map<String, bool> _permissionStatus = {};

  @override
  void initState() {
    super.initState();
    _checkInitialPermissions();
  }

  Future<void> _checkInitialPermissions() async {
    final status = await AppPermissionsService.checkPermissionStatus();
    if (mounted) {
      setState(() {
        _permissionStatus = status;
      });
    }
  }

  Future<void> _requestAndContinue() async {
    setState(() => _isRequesting = true);
    try {
      final status = await AppPermissionsService.requestAppPermissions();
      if (mounted) {
        setState(() {
          _permissionStatus = status;
          _isRequesting = false;
        });
        await _routeToNextScreen();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isRequesting = false);
        await _routeToNextScreen();
      }
    }
  }

  Future<void> _routeToNextScreen() async {
    final backupService = await ChatBackupService.create();
    final auth = context.read<AuthNotifier>();
    final hasBackup = backupService.hasExistingBackup();

    // If user is brand new or has no prior backup, skip restore screen completely!
    if (auth.isNewUser || !hasBackup) {
      await backupService.markRestoredOrSkipped();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ProfileSetupScreen(phoneNumber: widget.phoneNumber),
        ),
      );
    } else {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RestoreBackupScreen(phoneNumber: widget.phoneNumber),
        ),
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
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security_rounded,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  isMr ? 'परवानग्यांची आवश्यकता' : 'Permissions Required',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  isMr
                      ? 'व्हॉट्सअ‍ॅपप्रमाणे चॅटिंग, कृषी सल्ला, ऑडिओ/व्हिडिओ कॉल्स आणि पीक रोग निदानासाठी खालील परवानग्या आवश्यक आहेत:'
                      : 'To provide messaging, crop advisory, audio/video calls, and disease diagnosis, please grant the following permissions:',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: ListView(
                  children: [
                    _buildPermissionTile(
                      icon: Icons.camera_alt_rounded,
                      iconBg: const Color(0xFFE0F2FE),
                      iconColor: const Color(0xFF0284C7),
                      title: isMr ? 'कॅमेरा' : 'Camera',
                      subtitle: isMr
                          ? 'पिकांचे फोटो काढून AI रोग निदान व व्हिडिओ कॉलिंगसाठी'
                          : 'Take photos for AI crop diagnosis and video calling',
                      isGranted: _permissionStatus['camera'] ?? false,
                    ),
                    _buildPermissionTile(
                      icon: Icons.video_library_rounded,
                      iconBg: const Color(0xFFFEF3C7),
                      iconColor: const Color(0xFFD97706),
                      title: isMr ? 'फोटो आणि व्हिडिओ' : 'Photos and Videos',
                      subtitle: isMr
                          ? 'चॅटमध्ये व स्टेटसवर पिकांचे फोटो आणि व्हिडिओ शेअर करण्यासाठी'
                          : 'Share farm photos and 30-sec videos in chats and status',
                      isGranted: _permissionStatus['photos_videos'] ?? (_permissionStatus['camera'] ?? false),
                    ),
                    _buildPermissionTile(
                      icon: Icons.mic_rounded,
                      iconBg: const Color(0xFFDCFCE7),
                      iconColor: const Color(0xFF16A34A),
                      title: isMr ? 'मायक्रोफोन' : 'Microphone',
                      subtitle: isMr
                          ? 'कन्सल्टंटशी व्हॉइस मेसेज आणि कॉलवर बोलण्यासाठी'
                          : 'Send voice messages and talk to consultants on calls',
                      isGranted: _permissionStatus['microphone'] ?? false,
                    ),
                    _buildPermissionTile(
                      icon: Icons.contacts_rounded,
                      iconBg: const Color(0xFFD1FAE5),
                      iconColor: const Color(0xFF059669),
                      title: isMr ? 'संपर्क यादी' : 'Contacts',
                      subtitle: isMr
                          ? 'तुमच्या फोनमधील शेतकरी व सल्लागार मित्र शोधून थेट चॅट सुरू करण्यासाठी'
                          : 'Find fellow farmers and consultants from your address book',
                      isGranted: _permissionStatus['contacts'] ?? false,
                    ),
                    _buildPermissionTile(
                      icon: Icons.location_on_rounded,
                      iconBg: const Color(0xFFFEE2E2),
                      iconColor: const Color(0xFFDC2626),
                      title: isMr ? 'स्थान' : 'Location',
                      subtitle: isMr
                          ? 'हवामान अंदाज, बाजारभाव आणि जवळची रोपवाटिका शाखा शोधण्यासाठी'
                          : 'Access localized weather forecasts, market rates, and nearby nursery branches',
                      isGranted: _permissionStatus['location'] ?? false,
                    ),
                    _buildPermissionTile(
                      icon: Icons.notifications_active_rounded,
                      iconBg: const Color(0xFFF3E8FF),
                      iconColor: const Color(0xFF9333EA),
                      title: isMr ? 'सूचना' : 'Notifications',
                      subtitle: isMr
                          ? 'नवीन संदेश, कृषी सल्ला व बाजारभाव सूचनांसाठी'
                          : 'Receive timely alerts for new messages, advisory, and market updates',
                      isGranted: _permissionStatus['notifications'] ?? false,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isRequesting ? null : _requestAndContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 1,
                  ),
                  child: _isRequesting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          isMr ? 'मान्य करा आणि पुढे जा' : 'Allow & Continue',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    bool isGranted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                    ),
                    if (isGranted) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF16A34A)),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
