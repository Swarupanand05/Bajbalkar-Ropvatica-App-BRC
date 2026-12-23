import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/group_models.dart';
import '../state/group_notifier.dart';

class GroupSettingsScreen extends StatefulWidget {
  final GroupDetails group;

  const GroupSettingsScreen({super.key, required this.group});

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late String _whoCanEditInfo;
  late String _whoCanSendMessages;
  late String _whoCanAddMembers;
  int? _disappearingMessagesDuration;

  @override
  void initState() {
    super.initState();
    _whoCanEditInfo = widget.group.whoCanEditGroupInfo;
    _whoCanSendMessages = widget.group.whoCanSendMessages;
    _whoCanAddMembers = widget.group.whoCanAddMembers;
    _disappearingMessagesDuration = widget.group.disappearingMessagesDuration;
  }

  void _showRadioDialog({
    required String title,
    required String currentValue,
    required Function(String) onSelected,
    required bool isMr,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          return AlertDialog(
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<String>(
                  title: Text(isMr ? 'सर्व सदस्य' : 'All members'),
                  value: 'all',
                  groupValue: currentValue,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      setDlgState(() => currentValue = val);
                      onSelected(val);
                      Navigator.pop(ctx);
                    }
                  },
                ),
                RadioListTile<String>(
                  title: Text(isMr ? 'फक्त अॅडमिन' : 'Only admins'),
                  value: 'admins',
                  groupValue: currentValue,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      setDlgState(() => currentValue = val);
                      onSelected(val);
                      Navigator.pop(ctx);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  isMr ? 'रद्द करा' : 'Cancel',
                  style: const TextStyle(color: Color(0xFF008069)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDisappearingDialog(bool isMr) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          isMr ? 'मेसेज आपोआप नाहीसे होणे' : 'Disappearing messages',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        children: [
          _buildDisappearingOption(0, isMr ? 'बंद' : 'Off', isMr),
          _buildDisappearingOption(86400, isMr ? '२४ तास' : '24 hours', isMr),
          _buildDisappearingOption(604800, isMr ? '७ दिवस' : '7 days', isMr),
          _buildDisappearingOption(7776000, isMr ? '९० दिवस' : '90 days', isMr),
        ],
      ),
    );
  }

  Widget _buildDisappearingOption(int duration, String label, bool isMr) {
    return RadioListTile<int>(
      title: Text(label),
      value: duration,
      groupValue: _disappearingMessagesDuration ?? 0,
      activeColor: const Color(0xFF008069),
      onChanged: (val) async {
        Navigator.pop(context);
        setState(() => _disappearingMessagesDuration = val);
        await context.read<GroupNotifier>().updateGroupSettings(
          widget.group.id,
          disappearingMessagesDuration: val,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final groupNotifier = context.watch<GroupNotifier>();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: Text(
          isMr ? 'ग्रुप सेटिंग्ज' : 'Group settings',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 12),
          Container(
            color: Colors.white,
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    isMr ? 'ग्रुपची माहिती संपादित करा' : 'Edit group info',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    _whoCanEditInfo == 'admins'
                        ? (isMr ? 'फक्त अॅडमिन' : 'Only admins')
                        : (isMr ? 'सर्व सदस्य' : 'All members'),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () {
                    _showRadioDialog(
                      title: isMr ? 'ग्रुपची माहिती कोण संपादित करू शकते?' : 'Who can edit group info?',
                      currentValue: _whoCanEditInfo,
                      isMr: isMr,
                      onSelected: (val) async {
                        setState(() => _whoCanEditInfo = val);
                        await groupNotifier.updateGroupSettings(widget.group.id, whoCanEditGroupInfo: val);
                      },
                    );
                  },
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: Text(
                    isMr ? 'मेसेज पाठवा' : 'Send messages',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    _whoCanSendMessages == 'admins'
                        ? (isMr ? 'फक्त अॅडमिन' : 'Only admins')
                        : (isMr ? 'सर्व सदस्य' : 'All members'),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () {
                    _showRadioDialog(
                      title: isMr ? 'मेसेज कोण पाठवू शकते?' : 'Who can send messages?',
                      currentValue: _whoCanSendMessages,
                      isMr: isMr,
                      onSelected: (val) async {
                        setState(() => _whoCanSendMessages = val);
                        await groupNotifier.updateGroupSettings(widget.group.id, whoCanSendMessages: val);
                      },
                    );
                  },
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: Text(
                    isMr ? 'इतर सदस्य जोडा' : 'Add other members',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    _whoCanAddMembers == 'admins'
                        ? (isMr ? 'फक्त अॅडमिन' : 'Only admins')
                        : (isMr ? 'सर्व सदस्य' : 'All members'),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () {
                    _showRadioDialog(
                      title: isMr ? 'इतर सदस्य कोण जोडू शकते?' : 'Who can add other members?',
                      currentValue: _whoCanAddMembers,
                      isMr: isMr,
                      onSelected: (val) async {
                        setState(() => _whoCanAddMembers = val);
                        await groupNotifier.updateGroupSettings(widget.group.id, whoCanAddMembers: val);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            color: Colors.white,
            child: ListTile(
              title: Text(
                isMr ? 'मेसेज आपोआप नाहीसे होणे' : 'Disappearing messages',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              subtitle: Text(
                _disappearingMessagesDuration == 86400
                    ? (isMr ? '२४ तास' : '24 hours')
                    : _disappearingMessagesDuration == 604800
                        ? (isMr ? '७ दिवस' : '7 days')
                        : _disappearingMessagesDuration == 7776000
                            ? (isMr ? '९० दिवस' : '90 days')
                            : (isMr ? 'बंद' : 'Off'),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () => _showDisappearingDialog(isMr),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              isMr
                  ? 'फक्त ग्रुप अॅडमिन हे बदल करू शकतात. जेव्हा तुम्ही "फक्त अॅडमिन" निवडता, तेव्हा इतर सदस्य फक्त सूचना वाचू शकतात.'
                  : 'Only group admins can change these settings. When you select "Only admins", other members can only read announcements.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
