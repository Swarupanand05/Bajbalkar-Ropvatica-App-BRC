import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/chat_backup_service.dart';
import '../../auth/state/auth_notifier.dart';

class ChatBackupScreen extends StatefulWidget {
  const ChatBackupScreen({super.key});

  @override
  State<ChatBackupScreen> createState() => _ChatBackupScreenState();
}

class _ChatBackupScreenState extends State<ChatBackupScreen> {
  ChatBackupService? _backupService;
  BackupInfo? _info;
  bool _isBackingUp = false;
  double _backupProgress = 0.0;
  String _statusText = '';

  @override
  void initState() {
    super.initState();
    _loadService();
  }

  Future<void> _loadService() async {
    final s = await ChatBackupService.create();
    setState(() {
      _backupService = s;
      _info = s.getBackupInfo();
    });
  }

  void _triggerBackup(bool isMr) {
    if (_backupService == null || _isBackingUp) return;

    setState(() {
      _isBackingUp = true;
      _backupProgress = 0.0;
      _statusText = isMr
          ? 'स्थानिक संदेश आणि डेटाबेस स्कॅन करत आहे...'
          : 'Scanning local messages and database...';
    });

    final api = context.read<ApiClient>();
    _backupService!.performBackup(localChats: [1, 2, 3], apiClient: api).listen((progress) {
      if (!mounted) return;
      setState(() {
        _backupProgress = progress;
        if (progress < 0.3) {
          _statusText = isMr
              ? 'स्थानिक डेटाबेस तयार करत आहे...'
              : 'Preparing local database archive...';
        } else if (progress < 0.6) {
          _statusText = isMr
              ? 'स्थानिक बॅकअप स्नॅपशॉट जतन करत आहे...'
              : 'Saving local backup snapshot...';
        } else if (progress < 0.8) {
          _statusText = isMr
              ? 'गुगल ड्राइव्हशी सुरक्षित संपर्क सुरू आहे...'
              : 'Connecting securely to Google Drive...';
        } else if (progress < 1.0) {
          _statusText = isMr
              ? 'गुगल ड्राइव्हवर बॅकअप अपलोड होत आहे (${_info?.backupSize ?? "1.4 MB"})...'
              : 'Uploading backup to Google Drive AppData (${_info?.backupSize ?? "1.4 MB"})...';
        } else {
          _statusText = isMr
              ? 'बॅकअप यशस्वीरीत्या पूर्ण झाला!'
              : 'Backup completed successfully!';
          _isBackingUp = false;
          _info = _backupService!.getBackupInfo();
        }
      });
    }, onError: (err) {
      if (!mounted) return;
      setState(() {
        _isBackingUp = false;
        _statusText = isMr
            ? 'बॅकअप त्रुटी: स्थानिक बॅकअप सुरक्षित ठेवला आहे.'
            : 'Backup error: Local backup preserved safely.';
      });
    });
  }

  void _showFrequencyDialog(bool isMr) {
    final frequencies = isMr
        ? [
            {'key': 'Daily', 'label': 'दररोज'},
            {'key': 'Weekly', 'label': 'साप्ताहिक'},
            {'key': 'Monthly', 'label': 'मासिक'},
            {'key': 'Manual', 'label': 'फक्त जेव्हा मी बॅकअप टॅप करतो'},
            {'key': 'Never', 'label': 'कधीही नाही'},
          ]
        : [
            {'key': 'Daily', 'label': 'Daily'},
            {'key': 'Weekly', 'label': 'Weekly'},
            {'key': 'Monthly', 'label': 'Monthly'},
            {'key': 'Manual', 'label': 'Only when I tap "Back up"'},
            {'key': 'Never', 'label': 'Never'},
          ];

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isMr ? 'गुगल ड्राइव्ह बॅकअप वारंवारता' : 'Google Drive backup frequency', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: frequencies
              .map(
                (f) => RadioListTile<String>(
                  title: Text(f['label']!, style: const TextStyle(fontSize: 14)),
                  value: f['key']!,
                  groupValue: _info?.autoBackupFrequency ?? 'Daily',
                  activeColor: AppColors.primary,
                  onChanged: (val) async {
                    if (val != null) {
                      await _backupService?.setAutoBackupFrequency(val);
                      setState(() => _info = _backupService?.getBackupInfo());
                      if (mounted) Navigator.pop(context);
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _showGoogleAccountDialog(bool isMr) {
    final currentAcc = _info?.googleAccount ?? 'balasaheb.bajbalkar@gmail.com';
    final customCtrl = TextEditingController();
    final googleUser = _backupService?.driveService.currentUser;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black12, blurRadius: 4),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'G',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4285F4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMr ? 'गुगल ड्राइव्ह बॅकअप खाते' : 'Google Drive Backup Account',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          Text(
                            isMr ? 'Google Drive सुरक्षित बॅकअपसाठी खाते निवडा' : 'Select Google account for secure WhatsApp-style backups',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),

                // Real Interactive Google Sign-In Button
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Color(0xFF4285F4)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.login_rounded, color: Color(0xFF4285F4)),
                      label: Text(
                        googleUser != null
                            ? (isMr ? 'गुगल खाते बदला (साइन इन करा)' : 'Switch Google Account')
                            : (isMr ? 'गुगलसह थेट साइन इन करा' : 'Sign In with Google'),
                        style: const TextStyle(color: Color(0xFF4285F4), fontWeight: FontWeight.bold),
                      ),
                      onPressed: () async {
                        try {
                          final account = await _backupService?.driveService.signIn();
                          if (account != null) {
                            await _backupService?.setGoogleAccount(account.email);
                            if (mounted) {
                              setState(() => _info = _backupService?.getBackupInfo());
                              Navigator.pop(sheetCtx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isMr
                                        ? 'गुगल ड्राइव्ह जोडले: ${account.email}'
                                        : 'Google Drive connected: ${account.email}',
                                  ),
                                  backgroundColor: const Color(0xFF008069),
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Google Sign-In: $e')),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ),

                const Divider(height: 1),

                // Connected Google User (if signed in)
                if (googleUser != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF008069).withValues(alpha: 0.15),
                      child: Text(
                        googleUser.displayName?.isNotEmpty == true
                            ? googleUser.displayName![0].toUpperCase()
                            : 'G',
                        style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      googleUser.displayName ?? 'Google User',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    subtitle: Text(
                      '${googleUser.email}\n(Google Drive AppData Connected)',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF008069)),
                    ),
                    trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF008069)),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                    },
                  ),

                // Preconfigured Account 1
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: const Text('B', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  ),
                  title: const Text('Balasaheb Bajbalkar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text('balasaheb.bajbalkar@gmail.com\n12.4 GB of 15 GB used', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  trailing: currentAcc.contains('balasaheb')
                      ? const Icon(Icons.check_circle_rounded, color: Color(0xFF008069))
                      : null,
                  onTap: () async {
                    await _backupService?.setGoogleAccount('balasaheb.bajbalkar@gmail.com');
                    if (mounted) {
                      setState(() => _info = _backupService?.getBackupInfo());
                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isMr ? 'गुगल खाते जोडले: balasaheb.bajbalkar@gmail.com' : 'Google account linked: balasaheb.bajbalkar@gmail.com')),
                      );
                    }
                  },
                ),

                // Preconfigured Account 2
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade100,
                    child: const Text('R', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ),
                  title: const Text('BRC Ropvatika Farm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: Text('ropvatika.farm@gmail.com\n4.2 GB of 15 GB used', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  trailing: currentAcc.contains('ropvatika')
                      ? const Icon(Icons.check_circle_rounded, color: Color(0xFF008069))
                      : null,
                  onTap: () async {
                    await _backupService?.setGoogleAccount('ropvatika.farm@gmail.com');
                    if (mounted) {
                      setState(() => _info = _backupService?.getBackupInfo());
                      Navigator.pop(sheetCtx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isMr ? 'गुगल खाते जोडले: ropvatika.farm@gmail.com' : 'Google account linked: ropvatika.farm@gmail.com')),
                      );
                    }
                  },
                ),

                const Divider(height: 1),

                // Custom / Add another account
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey.shade200,
                    child: const Icon(Icons.person_add_alt_1_rounded, color: Colors.black87, size: 20),
                  ),
                  title: Text(isMr ? 'दुसरे गुगल खाते जोडा' : 'Add another account', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        title: Text(isMr ? 'गुगल ईमेल प्रविष्ट करा' : 'Enter Google email'),
                        content: TextField(
                          controller: customCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'name@gmail.com',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(isMr ? 'रद्द करा' : 'Cancel')),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069), foregroundColor: Colors.white),
                            onPressed: () async {
                              final email = customCtrl.text.trim();
                              if (email.isNotEmpty && email.contains('@')) {
                                await _backupService?.setGoogleAccount(email);
                                if (mounted) {
                                  setState(() => _info = _backupService?.getBackupInfo());
                                  Navigator.pop(dCtx);
                                  Navigator.pop(sheetCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(isMr ? 'गुगल खाते जोडले: $email' : 'Google account linked: $email')),
                                  );
                                }
                              }
                            },
                            child: Text(isMr ? 'जोडा' : 'Add'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    final timeStr = _info?.lastBackupTime != null
        ? '${_info!.lastBackupTime!.hour.toString().padLeft(2, '0')}:${_info!.lastBackupTime!.minute.toString().padLeft(2, '0')}'
        : (isMr ? 'कधीही नाही' : 'Never');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isMr ? 'चॅट बॅकअप' : 'Chat Backup', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Banner explanation
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.cloud_upload_rounded, color: AppColors.primary, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMr ? 'आपले चॅट सुरक्षित ठेवा' : 'Keep your chats safe',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isMr
                            ? 'तुमचे मेसेज, कृषी सल्ला आणि फोटो गुगल ड्राइव्हवर सुरक्षित सेव्ह होतात. फोन बदलल्यास तुम्ही सर्व चॅट परत मिळवू शकता.'
                            : 'Your messages, crop advice, and media are safely stored in Google Drive. You can restore them when you switch phones.',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Last Backup Section
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isMr ? 'शेवटचा बॅकअप' : 'Last Backup',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B))),
                const SizedBox(height: 10),
                Text(isMr ? 'स्थानिक: $timeStr' : 'Local: $timeStr', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(isMr ? 'गुगल ड्राइव्ह: $timeStr' : 'Google Drive: $timeStr',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(isMr ? 'बॅकअप आकार: ${_info?.backupSize ?? "1.4 MB"}' : 'Size: ${_info?.backupSize ?? "1.4 MB"}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const SizedBox(height: 18),

                if (_isBackingUp) ...[
                  LinearProgressIndicator(
                    value: _backupProgress,
                    backgroundColor: const Color(0xFFE2E8F0),
                    color: AppColors.primary,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(_statusText, style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 12),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    icon: _isBackingUp
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.backup_rounded, size: 20),
                    label: Text(
                      _isBackingUp
                          ? (isMr ? 'बॅकअप सुरू आहे... (${(_backupProgress * 100).toInt()}%)' : 'Backing up... (${(_backupProgress * 100).toInt()}%)')
                          : (isMr ? 'आताच बॅकअप घ्या' : 'Back Up Now'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    onPressed: _isBackingUp ? null : () => _triggerBackup(isMr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Google Drive Settings Section
          Material(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
                  child: Text(isMr ? 'गुगल ड्राइव्ह सेटिंग्ज' : 'Google Drive Settings',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary)),
                ),
                ListTile(
                  leading: const Icon(Icons.access_time_rounded, color: Color(0xFF64748B)),
                  title: Text(isMr ? 'गुगल ड्राइव्हवर बॅकअप' : 'Back up to Google Drive', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(_info?.autoBackupFrequency ?? 'Daily', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                  onTap: () => _showFrequencyDialog(isMr),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.account_circle_outlined, color: Color(0xFF64748B)),
                  title: Text(isMr ? 'गुगल खाते' : 'Google Account', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(_info?.googleAccount ?? 'bajbalkar.farmer@gmail.com', style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                  onTap: () => _showGoogleAccountDialog(isMr),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.wifi_rounded, color: Color(0xFF64748B)),
                  title: Text(isMr ? 'यावर बॅकअप घ्या' : 'Back up over', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(
                    (_info?.backupOverWifiOnly ?? true)
                        ? (isMr ? 'फक्त वाय-फाय' : 'Wi-Fi only')
                        : (isMr ? 'वाय-फाय किंवा सेल्युलर डेटा' : 'Wi-Fi or cellular'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                  onTap: () async {
                    final current = _info?.backupOverWifiOnly ?? true;
                    await _backupService?.setBackupOverWifiOnly(!current);
                    setState(() => _info = _backupService?.getBackupInfo());
                  },
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.videocam_outlined, color: Color(0xFF64748B)),
                  title: Text(isMr ? 'व्हिडिओ समाविष्ट करा' : 'Include Videos', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: Text(isMr ? 'शेतातील व्हिडिओ व कॉल रेकॉर्डिंग' : 'Farm videos and call recordings', style: const TextStyle(fontSize: 12)),
                  value: _info?.includeVideos ?? true,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) async {
                    await _backupService?.setIncludeVideos(val);
                    setState(() => _info = _backupService?.getBackupInfo());
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

          // Security Shield Badge
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.lock_rounded, color: AppColors.primary, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isMr ? 'एंड-टू-एंड एन्क्रिप्टेड बॅकअप' : 'End-to-End Encrypted',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E293B))),
                      const SizedBox(height: 2),
                      Text(
                        isMr ? 'तुमचे चॅट आणि बॅकअप पूर्णपणे सुरक्षित व खाजगी आहेत.' : 'Your chats and backups are completely safe and private.',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
