import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/biometric_auth_service.dart';
import '../../auth/state/auth_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import '../../chat/widgets/disappearing_timer_sheet.dart';
import '../../updates/models/status_models.dart';
import '../../updates/widgets/status_privacy_selector_sheet.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  String _lastSeen = 'Everyone';
  String _profilePhoto = 'My contacts';
  String _about = 'Everyone';
  String _status = 'My contacts';
  bool _readReceipts = true;
  String _disappearingTimer = 'Off';
  bool _appLock = false;
  String _autoLockTimeout = 'immediately';
  bool _screenSecurity = false;
  final int _blockedCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedPrivacyPreferences();
  }

  Future<void> _loadSavedPrivacyPreferences() async {
    final bio = BiometricAuthService.instance;
    final lockEnabled = await bio.isBiometricLockEnabled();
    final timeout = await bio.getAutoLockTimeout();
    final screenSec = await bio.isScreenSecurityEnabled();
    final readRec = await bio.isReadReceiptsEnabled();
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    String loadedStatus = _status;
    String loadedTimer = _disappearingTimer;
    try {
      final sp = await SharedPreferences.getInstance();
      final savedPrivacyKey = sp.getString('status_privacy_pref') ?? 'myContacts';
      final priv = StatusPrivacyExt.fromKey(savedPrivacyKey);
      loadedStatus = priv.label(isMr: isMr);

      final chat = context.read<ChatNotifier>();
      loadedTimer = disappearingTimerLabel(chat.globalDisappearingTimer, isMr: isMr);
    } catch (_) {}

    if (mounted) {
      setState(() {
        _appLock = lockEnabled;
        _autoLockTimeout = timeout;
        _screenSecurity = screenSec;
        _readReceipts = readRec;
        _status = loadedStatus;
        _disappearingTimer = loadedTimer;
        _isLoading = false;
      });
    }
  }

  Future<void> _onToggleAppLock(bool value) async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final bio = BiometricAuthService.instance;

    if (value) {
      final canAuth = await bio.canAuthenticate();
      if (!canAuth) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isMr 
                  ? 'या डिव्हाइसवर बायोमेट्रिक सुरक्षा उपलब्ध नाही'
                  : 'Biometric hardware is not available on this device',
              ),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
        return;
      }

      final authenticated = await bio.authenticate(
        localizedReason: isMr 
          ? 'अ‍ॅप लॉक सक्षम करण्यासाठी बायोमेट्रिक पुष्टी करा'
          : 'Confirm biometrics to enable App Lock',
      );

      if (authenticated) {
        await bio.setBiometricLockEnabled(true);
        if (mounted) {
          setState(() => _appLock = true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isMr ? 'अ‍ॅप लॉक यशस्वीरित्या सक्षम केले' : 'App Lock enabled successfully'),
              backgroundColor: const Color(0xFF008069),
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() => _appLock = false);
        }
      }
    } else {
      // Disable
      await bio.setBiometricLockEnabled(false);
      if (mounted) {
        setState(() => _appLock = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'अ‍ॅप लॉक अक्षम केले' : 'App Lock disabled'),
          ),
        );
      }
    }
  }

  Future<void> _onToggleScreenSecurity(bool value) async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final bio = BiometricAuthService.instance;
    await bio.setScreenSecurityEnabled(value);
    if (mounted) {
      setState(() => _screenSecurity = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? (isMr ? 'स्क्रीनशॉट प्रतिबंध सुरू केला' : 'Screenshot & recording protection enabled')
                : (isMr ? 'स्क्रीनशॉट प्रतिबंध बंद केला' : 'Screenshot protection disabled'),
          ),
          backgroundColor: value ? const Color(0xFF008069) : Colors.grey.shade700,
        ),
      );
    }
  }

  void _showSelectorDialog({
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (opt) => RadioListTile<String>(
                  title: Text(opt, style: const TextStyle(fontSize: 14)),
                  value: opt,
                  groupValue: currentValue,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      onSelected(val);
                      Navigator.pop(ctx);
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  String _formatAutoLockText(String timeout, bool isMr) {
    switch (timeout) {
      case '1m':
        return isMr ? '१ मिनिटानंतर' : 'After 1 minute';
      case '15m':
        return isMr ? '१५ मिनिटांनंतर' : 'After 15 minutes';
      case '30m':
        return isMr ? '३० मिनिटांनंतर' : 'After 30 minutes';
      case 'immediately':
      default:
        return isMr ? 'लगेच' : 'Immediately';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF008069))),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'गोपनीयता आणि सुरक्षा' : 'Privacy & Security', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'माझी वैयक्तिक माहिती कोण पाहू शकते' : 'Who can see my personal info',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'शेवटचे पाहिले आणि ऑनलाइन' : 'Last seen and online', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_lastSeen, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'शेवटचे पाहिले आणि ऑनलाइन' : 'Last seen and online',
              options: isMr 
                  ? ['प्रत्येकजण', 'माझे संपर्क', 'यांच्या व्यतिरिक्त सर्व...', 'कोणीही नाही']
                  : ['Everyone', 'My contacts', 'My contacts except...', 'Nobody'],
              currentValue: _lastSeen,
              onSelected: (v) => setState(() => _lastSeen = v),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'प्रोफाइल फोटो' : 'Profile photo', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_profilePhoto, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'प्रोफाइल फोटो' : 'Profile photo',
              options: isMr 
                  ? ['प्रत्येकजण', 'माझे संपर्क', 'यांच्या व्यतिरिक्त सर्व...', 'कोणीही नाही']
                  : ['Everyone', 'My contacts', 'My contacts except...', 'Nobody'],
              currentValue: _profilePhoto,
              onSelected: (v) => setState(() => _profilePhoto = v),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'माहिती आणि शेती तपशील' : 'About & Farm Info', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_about, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'माहिती' : 'About',
              options: isMr 
                  ? ['प्रत्येकजण', 'माझे संपर्क', 'कोणीही नाही']
                  : ['Everyone', 'My contacts', 'Nobody'],
              currentValue: _about,
              onSelected: (v) => setState(() => _about = v),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'स्टेटस गोपनीयता' : 'Status privacy', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_status, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () async {
              final sp = await SharedPreferences.getInstance();
              final savedKey = sp.getString('status_privacy_pref') ?? 'myContacts';
              final initialPriv = StatusPrivacyExt.fromKey(savedKey);
              if (!context.mounted) return;
              final res = await StatusPrivacySelectorSheet.show(
                context,
                initialPrivacy: initialPriv,
                isMr: isMr,
              );
              if (res != null && mounted) {
                await sp.setString('status_privacy_pref', res.privacy.key);
                setState(() => _status = res.privacy.label(isMr: isMr));
              }
            },
          ),
          SwitchListTile(
            title: Text(isMr ? 'वाचल्याची पोच' : 'Read receipts', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr 
                  ? 'बंद केल्यास संदेश वाचल्याची पोच दिसणार नाही'
                  : 'If turned off, you won\'t send or receive read receipts',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _readReceipts,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) async {
              await BiometricAuthService.instance.setReadReceiptsEnabled(val);
              setState(() => _readReceipts = val);
            },
          ),
          const Divider(height: 1),

          // Disappearing messages
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'गायब होणारे संदेश' : 'Disappearing messages',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'डिफॉल्ट संदेश टाइमर' : 'Default message timer', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_disappearingTimer, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () async {
              final chat = context.read<ChatNotifier>();
              final res = await DisappearingTimerSheet.show(
                context,
                currentTimer: chat.globalDisappearingTimer,
                isMr: isMr,
                conversationTitle: isMr ? 'नवीन संभाषणांसाठी' : 'For new chats',
              );
              if (res != null && mounted) {
                await chat.setGlobalDisappearingTimer(res);
                setState(() => _disappearingTimer = disappearingTimerLabel(res, isMr: isMr));
              }
            },
          ),
          const Divider(height: 1),

          // Security & App Lock (Hardware Shield)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.security, size: 18, color: Color(0xFF008069)),
                const SizedBox(width: 6),
                Text(
                  isMr ? 'हार्डवेअर सुरक्षा आणि प्रवेश' : 'Hardware Security & Access',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                ),
              ],
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint, color: Color(0xFF008069)),
            title: Text(isMr ? 'बायोमेट्रिक अ‍ॅप लॉक' : 'Biometric App Lock', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'अ‍ॅप उघडण्यासाठी फिंगरप्रिंट किंवा फेस आयडी वापरा' : 'Unlock with Fingerprint or Face ID',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _appLock,
            activeThumbColor: const Color(0xFF008069),
            onChanged: _onToggleAppLock,
          ),
          if (_appLock) ...[
            ListTile(
              contentPadding: const EdgeInsets.only(left: 72, right: 16),
              title: Text(isMr ? 'आपोआप लॉक करा' : 'Automatically lock', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: Text(
                _formatAutoLockText(_autoLockTimeout, isMr),
                style: const TextStyle(fontSize: 12, color: Color(0xFF008069), fontWeight: FontWeight.w600),
              ),
              onTap: () => _showSelectorDialog(
                title: isMr ? 'आपोआप लॉक करा' : 'Automatically lock',
                options: isMr 
                    ? ['लगेच', '१ मिनिटानंतर', '१५ मिनिटांनंतर', '३० मिनिटांनंतर']
                    : ['Immediately', 'After 1 minute', 'After 15 minutes', 'After 30 minutes'],
                currentValue: _formatAutoLockText(_autoLockTimeout, isMr),
                onSelected: (v) async {
                  String code = 'immediately';
                  if (v == 'After 1 minute' || v == '१ मिनिटानंतर') code = '1m';
                  if (v == 'After 15 minutes' || v == '१५ मिनिटांनंतर') code = '15m';
                  if (v == 'After 30 minutes' || v == '३० मिनिटांनंतर') code = '30m';
                  await BiometricAuthService.instance.setAutoLockTimeout(code);
                  setState(() => _autoLockTimeout = code);
                },
              ),
            ),
          ],
          SwitchListTile(
            secondary: const Icon(Icons.screenshot_monitor, color: Color(0xFF008069)),
            title: Text(isMr ? 'स्क्रीनशॉट सुरक्षा' : 'Screenshot Protection', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr 
                  ? 'स्क्रीनशॉट आणि स्क्रीन रेकॉर्डिंग पूर्णपणे रोखा'
                  : 'Block screenshots and screen recording in app',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _screenSecurity,
            activeThumbColor: const Color(0xFF008069),
            onChanged: _onToggleScreenSecurity,
          ),
          ListTile(
            leading: const Icon(Icons.block, color: Color(0xFF64748B)),
            title: Text(isMr ? 'ब्लॉक केलेले संपर्क' : 'Blocked contacts', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? '$_blockedCount संपर्क' : '$_blockedCount contacts',
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'कोणतेही ब्लॉक केलेले संपर्क नाहीत' : 'No blocked contacts')),
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
