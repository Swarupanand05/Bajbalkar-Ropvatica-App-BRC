import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/state/auth_notifier.dart';
import '../../auth/screens/language_selection_screen.dart';
import '../../auth/screens/profile_setup_screen.dart';
import '../../chat/screens/chat_backup_screen.dart';
import '../../chat/screens/chat_transfer_screen.dart';
import '../../chat/screens/broadcast_list_screen.dart';
import 'appearance_settings_screen.dart';
import 'notifications_settings_screen.dart';
import 'storage_data_settings_screen.dart';
import 'privacy_settings_screen.dart';
import 'accessibility_settings_screen.dart';
import 'linked_devices_screen.dart';
import 'farmer_profile_screen.dart';
import '../../chat/state/chat_notifier.dart';
import '../../auth/screens/whatsapp_welcome_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<AuthNotifier>().fetchCurrentUserProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final isMr = auth.currentLanguage == 'mr';
    final rawName = auth.currentUser?.fullName ?? auth.storage.userName;
    final String userPhone = auth.storage.userPhone ?? auth.currentUser?.phoneNumber ?? '';
    final String userName = (rawName != null && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : (userPhone.isNotEmpty ? userPhone : (isMr ? 'नाव प्रविष्ट करा' : 'Add your name'));
    
    final String cropName = auth.storage.userCropName ?? '';
    final double acres = auth.storage.userAcres;
    final String cropSubtitle = cropName.isNotEmpty
        ? '🌾 $cropName • $acres ${isMr ? "एकर" : "Acres"}'
        : '';
    final String village = auth.storage.userVillage ?? '';
    final String district = auth.storage.userDistrict ?? '';
    final String locationSubtitle = (village.isNotEmpty || district.isNotEmpty)
        ? '${cropSubtitle.isNotEmpty ? "$cropSubtitle • " : ""}📍 ${village.isNotEmpty ? village : ""}${village.isNotEmpty && district.isNotEmpty ? ", " : ""}${district.isNotEmpty ? district : ""}'
        : (cropSubtitle.isNotEmpty
            ? cropSubtitle
            : (isMr ? 'शेती व पीक तपशील जोडा' : 'Add farm & crop details'));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'सेटिंग्ज' : 'Settings',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            tooltip: isMr ? 'सेटिंग्ज शोधा' : 'Search settings',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Colors.white),
            tooltip: isMr ? 'प्रोफाइल संपादित करा' : 'Edit profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileSetupScreen(phoneNumber: '')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          // ── Profile Banner Tile (Matches WhatsApp Screenshot 4 & 5) ─
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FarmerProfileScreen()),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: const Color(0xFFE8F5E9),
                    child: Text(
                      userName.isNotEmpty && userName[0] != '+'
                          ? userName[0].toUpperCase()
                          : '👤',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          locationSubtitle,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.secondary, size: 28),
                    tooltip: isMr ? 'माझा QR कोड' : 'My QR Code',
                    onPressed: () => _showQrDialog(context, userName, userPhone),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, thickness: 1),

          // 1. Chats (Chat history, backup)
          _buildSettingsTile(
            icon: Icons.chat_outlined,
            title: isMr ? 'गप्पा आणि बॅकअप' : 'Chats & Backup',
            subtitle: isMr ? 'थीम, वॉलपेपर, चॅट इतिहास, गुगल ड्राइव्ह बॅकअप' : 'Theme, wallpapers, chat history, Google Drive backup',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatBackupScreen()),
              );
            },
          ),

          // 1b. Chat Transfer
          _buildSettingsTile(
            icon: Icons.phonelink_setup_rounded,
            title: isMr ? 'चॅट ट्रान्सफर' : 'Transfer chats',
            subtitle: isMr ? 'गुगल ड्राइव्हशिवाय थेट दुसऱ्या फोनवर चॅट हलवा' : 'Transfer chats directly to new phone without Google Drive',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatTransferScreen()),
              );
            },
          ),

          // 2. Appearance
          _buildSettingsTile(
            icon: Icons.palette_outlined,
            title: isMr ? 'देखावा' : 'Appearance',
            subtitle: isMr ? 'चॅट थीम, ॲप आयकॉन, डार्क मोड' : 'Chat theme, app icon, dark mode',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AppearanceSettingsScreen()),
              );
            },
          ),

          // 2b. Linked Devices
          _buildSettingsTile(
            icon: Icons.devices_rounded,
            title: isMr ? 'जोडलेली उपकरणे' : 'Linked devices',
            subtitle: isMr ? 'वेब, डेस्कटॉप किंवा टॅब्लेटवर ॲप जोडा' : 'Link BRC App on Web, Desktop, tablets',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LinkedDevicesScreen()),
              );
            },
          ),

          // 3. Broadcasts
          _buildSettingsTile(
            icon: Icons.broadcast_on_personal_outlined,
            title: isMr ? 'ब्रॉडकास्ट' : 'Broadcasts',
            subtitle: isMr ? 'शेतकऱ्यांना एकाच वेळी संदेश पाठवा' : 'Manage lists and send broadcasts to farmers',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BroadcastListScreen()),
              );
            },
          ),

          // 4. Notifications
          _buildSettingsTile(
            icon: Icons.notifications_outlined,
            title: isMr ? 'सूचना' : 'Notifications',
            subtitle: isMr ? 'मेसेज, ग्रुप आणि सल्ला टोन' : 'Message, group & advisory tones',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsSettingsScreen()),
              );
            },
          ),

          // 5. Storage and data
          _buildSettingsTile(
            icon: Icons.data_usage_rounded,
            title: isMr ? 'स्टोरेज आणि डेटा' : 'Storage and data',
            subtitle: isMr ? 'नेटवर्क वापर, फोटो ऑटो-डाउनलोड' : 'Network usage, auto-download photos',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StorageDataSettingsScreen()),
              );
            },
          ),

          // 6. Parental controls & Privacy
          _buildSettingsTile(
            icon: Icons.shield_outlined,
            title: isMr ? 'गोपनीयता व सुरक्षा' : 'Privacy & Security',
            subtitle: isMr ? 'ॲप लॉक, फिंगरप्रिंट, स्क्रीन सुरक्षा' : 'App lock, Fingerprint, Screen security',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacySettingsScreen()),
              );
            },
          ),

          // 7. Accessibility
          _buildSettingsTile(
            icon: Icons.accessibility_new_rounded,
            title: isMr ? 'सुलभता' : 'Accessibility',
            subtitle: isMr ? 'कॉन्ट्रास्ट वाढवा, फॉन्ट आकार, ॲनिमेशन' : 'Increase contrast, font size, animation',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AccessibilitySettingsScreen()),
              );
            },
          ),

          // 8. App language
          _buildSettingsTile(
            icon: Icons.language_rounded,
            title: isMr ? 'ॲपची भाषा' : 'App language',
            subtitle: isMr ? 'मराठी' : 'English',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LanguageSelectionScreen(isFromSettings: true)),
              );
            },
          ),

          // 9. Help and feedback
          _buildSettingsTile(
            icon: Icons.help_outline_rounded,
            title: isMr ? 'मदत आणि अभिप्राय' : 'Help and feedback',
            subtitle: isMr ? 'हेल्पलाइन: 9765797782 / 9673747158, गोपनीयता धोरण' : 'Helpline: 9765797782 / 9673747158, privacy policy',
            onTap: () {
              _showHelpDialog(context, isMr);
            },
          ),

          // 10. Invite a friend
          _buildSettingsTile(
            icon: Icons.group_add_outlined,
            title: isMr ? 'मित्राला आमंत्रित करा' : 'Invite a friend',
            subtitle: isMr ? 'इतर शेतकऱ्यांना बजबळकर ॲप सुचवा' : 'Share BRC App with other farmers',
            onTap: () => _showInviteSheet(context, isMr),
          ),

          // 11. App updates
          _buildSettingsTile(
            icon: Icons.system_update_rounded,
            title: isMr ? 'ॲप अद्यतने' : 'App updates',
            subtitle: isMr ? 'आवृत्ती २.४.०' : 'Version 2.4.0',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'तुमचे ॲप अद्ययावत आहे' : 'App is up to date')),
              );
            },
          ),

          const Divider(height: 24, thickness: 1),

          // 12. Accounts Centre
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.all_inclusive_rounded, size: 20, color: Color(0xFF64748B)),
                    const SizedBox(width: 8),
                    Text(
                      isMr ? 'खाते केंद्र' : 'Accounts Centre',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isMr
                      ? 'आपल्या सर्व सेवा, रोपवाटिका ऑर्डर्स व सल्ल्याचा अनुभव येथे व्यवस्थापित करा.'
                      : 'Control your experience across BRC WhatsApp, Nursery Orders, and Meta AI Advisory.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.3),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 13. Log out Tile
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: Text(
              isMr ? 'बाहेर पडा' : 'Log out',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
            ),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(
                    isMr ? 'बाहेर पडायचे आहे का?' : 'Log out of Bajbalkar Nursery?',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  content: Text(
                    isMr
                        ? 'आपला स्थानिक चॅट डेटा या डिव्हाइसवर सुरक्षित राहील. आपण मोबाइल नंबरद्वारे पुन्हा कधीही लॉग इन करू शकता.'
                        : 'Your local chat database and offline consults will stay saved on this device. You can log back in with your mobile number anytime.',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Color(0xFF008069))),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, elevation: 0),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(isMr ? 'बाहेर पडा' : 'Log out', style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                if (mounted) {
                  context.read<ChatNotifier>().clearConversations();
                }
                await auth.logout();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const WhatsAppWelcomeScreen()),
                  (route) => false,
                );
              }
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF64748B), size: 24),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF1E293B)),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
      ),
      onTap: onTap,
    );
  }

  void _showQrDialog(BuildContext context, String name, String phone) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Center(
          child: Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.qr_code_2_rounded, size: 160, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              isMr
                  ? 'आपला QR कोड खाजगी आहे. इतरांनी हा स्कॅन केल्यास ते आपल्याला थेट संपर्क यादीत जोडू शकतात.'
                  : 'Your QR code is private. If you share it with others, they can scan it with their camera to add you.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'बंद करा' : 'Close', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(BuildContext context, bool isMr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.support_agent, color: Color(0xFF008069)),
            const SizedBox(width: 8),
            Text(isMr ? 'बजबळकर रोपवाटिका मदत केंद्र' : 'Bajbalkar Nursery Help Center', style: const TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isMr ? '📞 मुख्य हेल्पलाइन: 9765797782' : '📞 Helpline: 9765797782', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(isMr ? '💬 व्हॉट्सॲप हेल्पलाईन: +91 9765797782' : '💬 WhatsApp Helpline: +91 9765797782', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069))),
            const SizedBox(height: 4),
            Text(isMr ? '🤖 24x7 AI कृषी बॉट' : '🤖 24x7 AI Agri Assistant', style: const TextStyle(fontSize: 12, color: Color(0xFF25D366), fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(isMr ? '📞 तांत्रिक सहाय्य: 9673747158' : '📞 Technical Support: 9673747158', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(isMr ? '📍 पत्ता: सोलापूर - सांगोला रोड, महाराष्ट्र' : '📍 Address: Solapur - Sangola Road, Maharashtra'),
            const SizedBox(height: 12),
            Text(
              isMr
                  ? 'शेतकरी बांधवांसाठी व्हॉट्सॲपवर थेट मोफत रोग निदान व फवारणी वेळापत्रक उपलब्ध आहे.'
                  : 'Crop advisory and disease diagnosis are available on WhatsApp for farmers.',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isMr ? 'ठीक आहे' : 'OK')),
        ],
      ),
    );
  }

  void _showInviteSheet(BuildContext context, bool isMr) {
    const shareUrl = 'https://ropvatika.com/app';
    final shareMsg = isMr
        ? '🌱 बजबळकर रोपवाटिका शेतकरी ॲप डाउनलोड करा आणि दर्जेदार कलमे, भाजीपाला व तज्ञ सल्ला मिळवा: $shareUrl'
        : '🌱 Download Bajbalkar Ropvatika Farmer App for premium saplings, seedlings and expert farm advice: $shareUrl';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF008069).withOpacity(0.12),
                    child: const Icon(Icons.share_rounded, color: Color(0xFF008069)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMr ? 'मित्राला आमंत्रित करा' : 'Invite a friend',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          isMr ? 'बजबळकर ॲप इतर शेतकऱ्यांसोबत शेअर करा' : 'Share BRC App with fellow farmers',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        shareUrl,
                        style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF008069)),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF008069),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(isMr ? 'कॉपी' : 'Copy'),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: shareMsg));
                        Navigator.pop(sheetCtx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isMr ? 'शेअर लिंक क्लिपबोर्डवर कॉपी केली!' : 'Share link copied to clipboard!'),
                            backgroundColor: const Color(0xFF008069),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF25D366)),
                title: Text(isMr ? 'WhatsApp वर शेअर करा' : 'Share on WhatsApp'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: shareMsg));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isMr ? 'मजकूर कॉपी केला. WhatsApp वर पाठवत आहे...' : 'Text copied. Opening WhatsApp share...'),
                      backgroundColor: const Color(0xFF008069),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.message_outlined, color: Colors.blue),
                title: Text(isMr ? 'SMS द्वारे पाठवा' : 'Send via SMS'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: shareMsg));
                  Navigator.pop(sheetCtx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isMr ? 'मजकूर कॉपी केला. SMS वर पाठवत आहे...' : 'Text copied. Opening SMS share...'),
                      backgroundColor: const Color(0xFF008069),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
