import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/state/auth_notifier.dart';

class NotificationsSettingsScreen extends StatefulWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  State<NotificationsSettingsScreen> createState() => _NotificationsSettingsScreenState();
}

class _NotificationsSettingsScreenState extends State<NotificationsSettingsScreen> {
  bool _conversationTones = true;
  bool _highPriorityMessages = true;
  bool _reactionNotifications = true;

  String _messageTone = 'Ropvatika Chime';
  String _messageVibrate = 'Default';
  String _messageLight = 'Green';

  String _groupTone = 'Agro Bell';
  String _groupVibrate = 'Default';

  String _callRingtone = 'BRC Melody';
  String _callVibrate = 'Default';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      setState(() {
        _conversationTones = sp.getBool('notif_conv_tones') ?? true;
        _highPriorityMessages = sp.getBool('notif_high_priority') ?? true;
        _reactionNotifications = sp.getBool('notif_reaction') ?? true;

        _messageTone = sp.getString('notif_msg_tone') ?? 'Ropvatika Chime';
        _messageVibrate = sp.getString('notif_msg_vibrate') ?? 'Default';
        _messageLight = sp.getString('notif_msg_light') ?? 'Green';

        _groupTone = sp.getString('notif_grp_tone') ?? 'Agro Bell';
        _groupVibrate = sp.getString('notif_grp_vibrate') ?? 'Default';

        _callRingtone = sp.getString('notif_call_ringtone') ?? 'BRC Melody';
        _callVibrate = sp.getString('notif_call_vibrate') ?? 'Default';
      });
    } catch (_) {}
  }

  Future<void> _saveBool(String key, bool val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(key, val);
  }

  Future<void> _saveString(String key, String val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(key, val);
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

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    final vibrateOptions = isMr
        ? ['बंद', 'डिफॉल्ट', 'लहान', 'दीर्घ']
        : ['Off', 'Default', 'Short', 'Long'];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'सूचना' : 'Notifications', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: Text(isMr ? 'संभाषण ध्वनी' : 'Conversation tones', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'येणाऱ्या व जाणाऱ्या संदेशांसाठी आवाज वाजवा' : 'Play sounds for incoming and outgoing messages',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _conversationTones,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _conversationTones = val);
              _saveBool('notif_conv_tones', val);
            },
          ),
          const Divider(height: 1),

          // Messages Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'संदेश' : 'Messages',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'सूचना टोन' : 'Notification tone', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_messageTone, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'सूचना टोन' : 'Notification tone',
              options: isMr
                  ? ['रोपवाटिका ट्यून', 'सनराइज टोन', 'वॉटर ड्रॉप', 'हार्मोनिक्स', 'काहीही नाही']
                  : ['Ropvatika Chime', 'Sunrise Crop Tone', 'Water Drop', 'Harmonics', 'None'],
              currentValue: _messageTone,
              onSelected: (v) {
                setState(() => _messageTone = v);
                _saveString('notif_msg_tone', v);
              },
            ),
          ),
          ListTile(
            title: Text(isMr ? 'व्हायब्रेट' : 'Vibrate', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_messageVibrate, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'व्हायब्रेट' : 'Vibrate',
              options: vibrateOptions,
              currentValue: _messageVibrate,
              onSelected: (v) {
                setState(() => _messageVibrate = v);
                _saveString('notif_msg_vibrate', v);
              },
            ),
          ),
          ListTile(
            title: Text(isMr ? 'प्रकाश' : 'Light', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_messageLight, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'प्रकाश' : 'Light',
              options: isMr
                  ? ['काहीही नाही', 'पांढरा', 'लाल', 'पिवळा', 'हिरवा', 'सायन', 'निळा', 'जांभळा']
                  : ['None', 'White', 'Red', 'Yellow', 'Green', 'Cyan', 'Blue', 'Purple'],
              currentValue: _messageLight,
              onSelected: (v) {
                setState(() => _messageLight = v);
                _saveString('notif_msg_light', v);
              },
            ),
          ),
          SwitchListTile(
            title: Text(isMr ? 'उच्च प्राधान्य सूचना वापरा' : 'Use high priority notifications', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'स्क्रीनच्या वरच्या भागात सूचना पूर्वावलोकन दाखवा' : 'Show previews of notifications at the top of the screen',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _highPriorityMessages,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _highPriorityMessages = val);
              _saveBool('notif_high_priority', val);
            },
          ),
          SwitchListTile(
            title: Text(isMr ? 'प्रतिक्रिया सूचना' : 'Reaction notifications', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'तुम्ही पाठवलेल्या संदेशांवरील प्रतिक्रियांची सूचना दाखवा' : 'Show notifications for reactions to messages you send',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _reactionNotifications,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _reactionNotifications = val);
              _saveBool('notif_reaction', val);
            },
          ),
          const Divider(height: 1),

          // Groups Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'ग्रुप्स' : 'Groups',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'ग्रुप सूचना टोन' : 'Notification tone', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_groupTone, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'ग्रुप सूचना टोन' : 'Group Notification tone',
              options: isMr
                  ? ['कृषी घंटा', 'शेतकरी अलर्ट', 'इको पल्स', 'काहीही नाही']
                  : ['Agro Bell', 'Farmers Alert', 'Echo Pulse', 'None'],
              currentValue: _groupTone,
              onSelected: (v) {
                setState(() => _groupTone = v);
                _saveString('notif_grp_tone', v);
              },
            ),
          ),
          ListTile(
            title: Text(isMr ? 'व्हायब्रेट' : 'Vibrate', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_groupVibrate, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'ग्रुप व्हायब्रेट' : 'Group Vibrate',
              options: vibrateOptions,
              currentValue: _groupVibrate,
              onSelected: (v) {
                setState(() => _groupVibrate = v);
                _saveString('notif_grp_vibrate', v);
              },
            ),
          ),
          const Divider(height: 1),

          // Calls Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'कॉल' : 'Calls',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'रिंगटोन' : 'Ringtone', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_callRingtone, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'कॉल रिंगटोन' : 'Call Ringtone',
              options: isMr
                  ? ['बीआरसी रिंगटोन', 'कृषी सल्लागार चाइम', 'ग्रीन मेडो', 'मूळ रिंगटोन']
                  : ['BRC Melody', 'Agronomist Chime', 'Green Meadow', 'Basic Ringtone'],
              currentValue: _callRingtone,
              onSelected: (v) {
                setState(() => _callRingtone = v);
                _saveString('notif_call_ringtone', v);
              },
            ),
          ),
          ListTile(
            title: Text(isMr ? 'व्हायब्रेट' : 'Vibrate', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_callVibrate, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showSelectorDialog(
              title: isMr ? 'कॉल व्हायब्रेट' : 'Call Vibrate',
              options: vibrateOptions,
              currentValue: _callVibrate,
              onSelected: (v) {
                setState(() => _callVibrate = v);
                _saveString('notif_call_vibrate', v);
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
