import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';

class CreateCallLinkScreen extends StatefulWidget {
  const CreateCallLinkScreen({super.key});

  @override
  State<CreateCallLinkScreen> createState() => _CreateCallLinkScreenState();
}

class _CreateCallLinkScreenState extends State<CreateCallLinkScreen> {
  bool _isVideo = true;
  late final String _linkId;

  @override
  void initState() {
    super.initState();
    _linkId = 'agro-${DateTime.now().millisecondsSinceEpoch % 100000}';
  }

  String get _fullUrl => 'https://call.bajbalkar.app/c/$_linkId?type=${_isVideo ? "video" : "voice"}';

  void _showCallTypePicker() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    isMr ? 'कॉल प्रकार' : 'Call type',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ),
              ),
              RadioListTile<bool>(
                title: Text(isMr ? 'व्हिडिओ कॉल' : 'Video'),
                value: true,
                groupValue: _isVideo,
                activeColor: const Color(0xFF008069),
                onChanged: (val) {
                  setState(() => _isVideo = val!);
                  Navigator.pop(ctx);
                },
              ),
              RadioListTile<bool>(
                title: Text(isMr ? 'व्हॉइस कॉल' : 'Voice'),
                value: false,
                groupValue: _isVideo,
                activeColor: const Color(0xFF008069),
                onChanged: (val) {
                  setState(() => _isVideo = val!);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _copyLink() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    Clipboard.setData(ClipboardData(text: _fullUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMr ? 'कॉल लिंक कॉपी झाली!' : 'Call link copied to clipboard!'),
        backgroundColor: const Color(0xFF008069),
      ),
    );
  }

  void _shareLink() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    Clipboard.setData(ClipboardData(text: 'Join my Bajbalkar Agro call: $_fullUrl'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMr ? 'कॉल आमंत्रण संदेश कॉपी झाला. चॅट किंवा WhatsApp वर पेस्ट करा.' : 'Call invite link copied. Paste in chat or WhatsApp.'),
        backgroundColor: const Color(0xFF008069),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'कॉल लिंक तयार करा' : 'Create call link', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Info banner
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text(
              isMr
                  ? 'बजबळकर ॲप असणारे सर्व शेतकरी व सल्लागार या लिंकवरून थेट कॉलमध्ये सामील होऊ शकतात. ही लिंक केवळ विश्वासू व्यक्तींसोबत शेअर करा.'
                  : 'Anyone with Bajbalkar app can use this link to join this call. Only share it with people you trust.',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, height: 1.4),
            ),
          ),

          // Link Preview Box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF008069),
                  radius: 24,
                  child: Icon(_isVideo ? Icons.videocam_rounded : Icons.call_rounded, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _fullUrl,
                        style: const TextStyle(
                          color: Color(0xFF0284C7),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isVideo
                            ? (isMr ? 'व्हिडिओ कॉल लिंक' : 'Video call link')
                            : (isMr ? 'व्हॉइस कॉल लिंक' : 'Voice call link'),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          const Divider(),

          // Call Type Selector
          ListTile(
            leading: const Icon(Icons.settings_voice_rounded, color: Color(0xFF475569)),
            title: Text(isMr ? 'कॉल प्रकार' : 'Call type', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            subtitle: Text(
              _isVideo ? (isMr ? 'व्हिडिओ' : 'Video') : (isMr ? 'व्हॉइस' : 'Voice'),
              style: const TextStyle(fontSize: 13, color: Color(0xFF008069), fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: _showCallTypePicker,
          ),

          const Divider(indent: 56),

          // Share Options
          ListTile(
            leading: const Icon(Icons.share_rounded, color: Color(0xFF475569)),
            title: Text(isMr ? 'लिंक पाठवा' : 'Share link', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            subtitle: Text(
              isMr ? 'WhatsApp, SMS किंवा इतर ॲप्सद्वारे शेअर करा' : 'Share link via WhatsApp or other apps',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: _shareLink,
          ),

          const Divider(indent: 56),

          ListTile(
            leading: const Icon(Icons.copy_rounded, color: Color(0xFF475569)),
            title: Text(isMr ? 'लिंक कॉपी करा' : 'Copy link', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            subtitle: Text(
              isMr ? 'क्लिपबोर्डवर कॉपी करून कुठेही पेस्ट करा' : 'Copy link to clipboard',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: _copyLink,
          ),

          const Divider(indent: 56),

          ListTile(
            leading: const Icon(Icons.send_rounded, color: Color(0xFF008069)),
            title: Text(
              isMr ? 'बजबळकर चॅटमध्ये लिंक पाठवा' : 'Send link in Bajbalkar Chat',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Color(0xFF008069)),
            ),
            subtitle: Text(
              isMr ? 'शेतकरी मित्रांच्या चॅटमध्ये थेट लिंक पाठवा' : 'Send call link directly in a chat',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'चॅट निवडून कॉल लिंक पेस्ट करा.' : 'Select a chat to paste call link.')),
              );
            },
          ),

          const SizedBox(height: 40),

          // Security footer
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_rounded, size: 14, color: Color(0xFF94A3B8)),
              const SizedBox(width: 6),
              Text(
                isMr ? 'सुरक्षित व एंड-टू-एंड एन्क्रिप्टेड' : 'End-to-end encrypted',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
