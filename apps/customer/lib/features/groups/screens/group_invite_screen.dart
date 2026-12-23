import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/group_models.dart';
import '../state/group_notifier.dart';

class GroupInviteScreen extends StatefulWidget {
  final GroupDetails group;

  const GroupInviteScreen({super.key, required this.group});

  @override
  State<GroupInviteScreen> createState() => _GroupInviteScreenState();
}

class _GroupInviteScreenState extends State<GroupInviteScreen> {
  String? _inviteCode;
  String? _inviteLink;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInviteLink();
  }

  Future<void> _loadInviteLink() async {
    final notifier = context.read<GroupNotifier>();
    final data = await notifier.getInviteCode(widget.group.id);
    if (mounted) {
      setState(() {
        _inviteCode = data?['code'] ?? widget.group.inviteCode ?? 'brc_invite_${widget.group.id}';
        _inviteLink = data?['link'] ?? 'https://ropvatika.app/invite/$_inviteCode';
        _isLoading = false;
      });
    }
  }

  Future<void> _resetInviteLink() async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isMr ? 'लिंक रीसेट करायची का?' : 'Reset invite link?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          isMr
              ? 'जर तुम्ही ही लिंक रीसेट केली, तर जुनी लिंक काम करणार नाही आणि कोणीही त्यावरून ग्रुपमध्ये येऊ शकणार नाही.'
              : 'If you reset this link, the previous invite link will no longer work and no one will be able to use it to join this group.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMr ? 'रीसेट करा' : 'Reset Link', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      final notifier = context.read<GroupNotifier>();
      final data = await notifier.revokeInviteCode(widget.group.id);
      if (mounted) {
        setState(() {
          _inviteCode = data?['code'] ?? 'brc_invite_${widget.group.id}';
          _inviteLink = data?['link'] ?? 'https://ropvatika.app/invite/$_inviteCode';
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'ग्रुप लिंक रीसेट करण्यात आली' : 'Group invite link reset'),
          ),
        );
      }
    }
  }

  void _showQrCodeModal(bool isMr) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.group.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                isMr ? 'ग्रुपमध्ये सामील होण्यासाठी QR कोड स्कॅन करा' : 'Scan this QR code to join this group',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 180,
                  color: Color(0xFF008069),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.copy, color: Color(0xFF008069)),
                  label: Text(
                    isMr ? 'लिंक कॉपी करा' : 'Copy Link',
                    style: const TextStyle(color: Color(0xFF008069)),
                  ),
                  onPressed: () {
                    if (_inviteLink != null) {
                      Clipboard.setData(ClipboardData(text: _inviteLink!));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isMr ? 'लिंक कॉपी केली' : 'Link copied')),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: Text(
          isMr ? 'लिंकद्वारे आमंत्रित करा' : 'Invite via link',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // Top Header Card
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: const Color(0xFF008069).withOpacity(0.15),
                        child: const Icon(Icons.groups_rounded, color: Color(0xFF008069), size: 30),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.group.name,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _inviteLink ?? '',
                              style: const TextStyle(
                                color: Color(0xFF0284C7),
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    isMr
                        ? 'ही लिंक असणारी कोणतीही व्यक्ती या ग्रुपमध्ये सामील होऊ शकते. फक्त तुम्ही विश्वास ठेवता अशा व्यक्तींशीच ही लिंक शेअर करा.'
                        : 'Anyone with this link can join this group. Only share it with people you trust.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12, height: 1.4),
                  ),
                ),
                // Actions List
                Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF008069),
                          radius: 20,
                          child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                        ),
                        title: Text(
                          isMr ? 'रोपवाटिका अॅपद्वारे लिंक पाठवा' : 'Send link via BRC App',
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                        ),
                        onTap: () {
                          if (_inviteLink != null) {
                            Clipboard.setData(ClipboardData(text: _inviteLink!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isMr ? 'लिंक कॉपी केली, तुम्ही आता मेसेजमध्ये पाठवू शकता' : 'Link copied to clipboard to send'),
                                backgroundColor: const Color(0xFF008069),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 64),
                      ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE2E8F0),
                          radius: 20,
                          child: Icon(Icons.copy_rounded, color: Color(0xFF334155), size: 20),
                        ),
                        title: Text(
                          isMr ? 'लिंक कॉपी करा' : 'Copy link',
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                        ),
                        onTap: () {
                          if (_inviteLink != null) {
                            Clipboard.setData(ClipboardData(text: _inviteLink!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isMr ? 'लिंक कॉपी केली' : 'Link copied to clipboard'),
                                backgroundColor: const Color(0xFF008069),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 64),
                      ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE2E8F0),
                          radius: 20,
                          child: Icon(Icons.qr_code_rounded, color: Color(0xFF334155), size: 20),
                        ),
                        title: Text(
                          isMr ? 'QR कोड' : 'QR code',
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
                        ),
                        onTap: () => _showQrCodeModal(isMr),
                      ),
                      const Divider(height: 1, indent: 64),
                      ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFEE2E2),
                          radius: 20,
                          child: Icon(Icons.link_off_rounded, color: Colors.red, size: 20),
                        ),
                        title: Text(
                          isMr ? 'लिंक रीसेट करा' : 'Reset link',
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.red),
                        ),
                        onTap: _resetInviteLink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
