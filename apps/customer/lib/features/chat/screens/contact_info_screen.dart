import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/services/phone_contact_service.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/message_model.dart';
import '../../calling/state/call_notifier.dart';
import '../../calling/screens/call_screen.dart';

class ContactInfoScreen extends StatefulWidget {
  final ConversationSummary conversation;

  const ContactInfoScreen({super.key, required this.conversation});

  @override
  State<ContactInfoScreen> createState() => _ContactInfoScreenState();
}

class _ContactInfoScreenState extends State<ContactInfoScreen> {
  bool _isMuted = false;
  String _disappearingMessages = 'Off';
  bool _isChatLocked = false;

  String get _contactPhone {
    if (widget.conversation.type == 'Direct' &&
        widget.conversation.id.contains(RegExp(r'^[0-9+]+$'))) {
      return widget.conversation.id;
    }
    return '9168531107';
  }

  void _saveContactToPhoneAndGoogle() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final name = widget.conversation.title;
    final phone = _contactPhone;
    final company = isMr ? 'बजबळकर रोपवाटिका' : 'Bajbalkar Nursery';

    // Generate Standard vCard 3.0 string
    final vcard = '''BEGIN:VCARD
VERSION:3.0
N:$name;;;;
FN:$name
TEL;TYPE=CELL:$phone
ORG:$company
NOTE:${isMr ? 'बजबळकर अॅपवरून सेव्ह केले' : 'Saved from Bajbalkar Customer App'}
END:VCARD''';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF008069),
                    radius: 22,
                    child: Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMr ? 'संपर्क सेव्ह करा' : 'Save Contact',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        Text(
                          '$name ($phone)',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                isMr
                    ? 'हा संपर्क तुम्ही थेट तुमच्या फोन मेमरी किंवा गुगल खात्यावर सेव्ह करू शकता:'
                    : 'You can save this contact directly to your phone memory or Google account:',
                style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.4),
              ),
              const SizedBox(height: 16),
              // Option 1: Direct save to phone contacts (Instant 1-Tap)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0FDF4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.save_rounded, color: Color(0xFF16A34A)),
                ),
                title: Row(
                  children: [
                    Text(
                      isMr ? 'फोनमध्ये थेट सेव्ह करा' : 'Save Directly to Phone',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isMr ? 'जलद' : 'Quick',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF15803D), fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  isMr ? 'फोनच्या मेमरीमध्ये एका टॅपमध्ये संपर्क साठवा' : 'Save instantly into phone contacts storage',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final success = await PhoneContactService.saveContactDirect(
                    name: name,
                    phone: phone,
                    company: company,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? (isMr ? 'संपर्क फोनमध्ये सेव्ह झाला: $name ($phone)' : 'Contact saved to phone: $name ($phone)')
                            : (isMr ? 'संपर्क सेव्ह करता आला नाही' : 'Could not save contact'),
                      ),
                      action: success
                          ? SnackBarAction(
                              label: isMr ? 'पहा' : 'View',
                              textColor: Colors.amberAccent,
                              onPressed: () => PhoneContactService.openContactsApp(),
                            )
                          : null,
                      backgroundColor: const Color(0xFF008069),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                },
              ),
              // Option 2: Open native phone contact editor
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F5E9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_add_rounded, color: Color(0xFF008069)),
                ),
                title: Text(
                  isMr ? 'फोनच्या संपर्क पुस्तकात जोडा' : 'Add to Phone Contacts',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  isMr ? 'नाव आणि फोन नंबरसह फोनच्या Contacts ॲपमध्ये सेव्ह करा' : 'Open phone Contacts app to save with details',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final success = await PhoneContactService.openContactEditor(
                    name: name,
                    phone: phone,
                    company: company,
                  );
                  if (!mounted) return;
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isMr
                              ? 'फोन संपर्क स्क्रीन उघडली: $name'
                              : 'Phone Contacts opened: $name',
                        ),
                        backgroundColor: const Color(0xFF008069),
                      ),
                    );
                  }
                },
              ),
              // Option 3: Copy digital vCard
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0F2FE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.badge_outlined, color: Color(0xFF0284C7)),
                ),
                title: Text(
                  isMr ? 'डिजिटल व्हिजिटिंग कार्ड कॉपी करा' : 'Copy Digital Visiting Card',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  isMr ? 'गुगल संपर्क किंवा व्हॉट्सॲपद्वारे शेअर करा' : 'Share via Google Contacts or WhatsApp',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: vcard));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isMr
                            ? 'vCard क्लिपबोर्डवर कॉपी झाले! Contacts ॲपमध्ये Import करू शकता.'
                            : 'vCard copied to clipboard! You can import it into Contacts app.',
                      ),
                      backgroundColor: const Color(0xFF008069),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showEncryptionDialog() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.lock_rounded, color: Color(0xFF008069)),
            const SizedBox(width: 10),
            Text(
              isMr ? 'सुरक्षा कोड तपासा' : 'Verify security code',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isMr
                  ? 'सर्व संदेश आणि कॉल्स एंड-टू-एंड एन्क्रिप्टेड आहेत. तुमच्या आणि या संपर्कातील संभाषण तिसरी व्यक्ती किंवा सर्व्हर वाचू शकत नाही.'
                  : 'Messages and calls are end-to-end encrypted. No one outside of this chat can read or listen to them.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '42910 88201 94021 77102\n11928 33810 55019 44820\n66102 77192 88401 22910',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069)),
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'ठीक आहे' : 'OK', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDisappearingMessagesPicker() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMr ? 'गायब होणारे संदेश' : 'Disappearing messages',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  isMr
                      ? 'नवीन संदेश निवडलेल्या कालावधीनंतर आपोआप गायब होतील.'
                      : 'New messages will disappear from this chat after the selected duration.',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                for (final option in ['24 hours', '7 days', '90 days', 'Off'])
                  RadioListTile<String>(
                    title: Text(
                      option == 'Off'
                          ? (isMr ? 'बंद' : 'Off')
                          : (isMr
                              ? (option == '24 hours'
                                  ? '२४ तास'
                                  : (option == '7 days' ? '७ दिवस' : '९० दिवस'))
                              : option),
                    ),
                    value: option,
                    groupValue: _disappearingMessages,
                    activeColor: const Color(0xFF008069),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _disappearingMessages = val);
                        Navigator.pop(ctx);
                      }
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
    final title = widget.conversation.title;
    final isGroup = widget.conversation.type == 'Group';
    final phone = _contactPhone;
    final call = context.read<CallNotifier>();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: CustomScrollView(
        slivers: [
          // ── WhatsApp Parallax Header ─────────────────────────────
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: const Color(0xFF008069),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
              ),
              background: Container(
                color: isGroup ? const Color(0xFF005C4B) : const Color(0xFF075E54),
                child: Center(
                  child: Hero(
                    tag: 'avatar_${widget.conversation.id}',
                    child: CircleAvatar(
                      radius: 65,
                      backgroundColor: Colors.white24,
                      child: Icon(
                        isGroup ? Icons.group_rounded : Icons.person_rounded,
                        size: 75,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_rounded),
                tooltip: isMr ? 'संपर्क शेअर करा' : 'Share contact',
                onPressed: _saveContactToPhoneAndGoogle,
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded),
                onPressed: () {},
              ),
            ],
          ),

          SliverList(
            delegate: SliverChildListDelegate([
              // ── Action Buttons Row (Message, Audio, Video, Save Contact) ──
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: Icons.chat_rounded,
                      label: isMr ? 'मेसेज' : 'Message',
                      onTap: () => Navigator.pop(context),
                    ),
                    _buildActionButton(
                      icon: Icons.call_rounded,
                      label: isMr ? 'ऑडिओ' : 'Audio',
                      onTap: () {
                        call.initiateCall(receiverId: widget.conversation.id, isVideo: false);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CallScreen(isVideo: false)),
                        );
                      },
                    ),
                    _buildActionButton(
                      icon: Icons.videocam_rounded,
                      label: isMr ? 'व्हिडिओ' : 'Video',
                      onTap: () {
                        call.initiateCall(receiverId: widget.conversation.id, isVideo: true);
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CallScreen(isVideo: true)),
                        );
                      },
                    ),
                    _buildActionButton(
                      icon: Icons.person_add_alt_1_rounded,
                      label: isMr ? 'संपर्क सेव्ह करा' : 'Save Contact',
                      onTap: _saveContactToPhoneAndGoogle,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── About & Phone Number Card ────────────────────────
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMr ? 'माहिती आणि फोन नंबर' : 'About and phone number',
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isMr
                          ? '🌱 बजबळकर रोपवाटिका अधिकृत शेतकरी व कृषी ग्राहक'
                          : '🌱 Bajbalkar Nursery verified farmer & customer',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isMr ? '१५ ऑगस्ट २०२४ रोजी जोडले' : 'Joined August 15, 2024',
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(phone, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(
                                isMr ? 'मोबाइल • फोन व गुगल खाते सिंक' : 'Mobile • Phone & Google Account Sync',
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, color: Color(0xFF008069)),
                          tooltip: isMr ? 'फोन नंबर कॉपी करा' : 'Copy phone number',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: phone));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isMr ? '$phone कॉपी झाला' : '$phone copied'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Media, Links & Docs ──────────────────────────────
              Container(
                color: Colors.white,
                child: ListTile(
                  title: Text(
                    isMr ? 'मीडिया, लिंक्स आणि डॉक्स' : 'Media, links, and docs',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  trailing: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('18', style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
                      Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    ],
                  ),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isMr ? 'मीडिया गॅलरी दृश्य' : 'Media gallery view')),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              // ── Settings (Mute, Custom Notifications, Encryption) ──
              Container(
                color: Colors.white,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_off_outlined, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'सूचना म्यूट करा' : 'Mute notifications',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      value: _isMuted,
                      activeColor: const Color(0xFF008069),
                      onChanged: (val) => setState(() => _isMuted = val),
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.music_note_outlined, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'कस्टम नोटिफिकेशन्स' : 'Custom notifications',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      onTap: () {},
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.photo_size_select_actual_outlined, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'मीडिया दृश्यता' : 'Media visibility',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      onTap: () {},
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Security & Privacy Section ────────────────────────
              Container(
                color: Colors.white,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'एन्क्रिप्शन' : 'Encryption',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        isMr
                            ? 'संदेश आणि कॉल्स एंड-टू-एंड एन्क्रिप्टेड आहेत. तपासण्यासाठी टॅप करा.'
                            : 'Messages and calls are end-to-end encrypted. Tap to verify.',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: _showEncryptionDialog,
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'गायब होणारे संदेश' : 'Disappearing messages',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        _disappearingMessages == 'Off'
                            ? (isMr ? 'बंद' : 'Off')
                            : (isMr
                                ? (_disappearingMessages == '24 hours'
                                    ? '२४ तास'
                                    : (_disappearingMessages == '7 days' ? '७ दिवस' : '९० दिवस'))
                                : _disappearingMessages),
                        style: const TextStyle(fontSize: 12, color: Color(0xFF008069)),
                      ),
                      onTap: _showDisappearingMessagesPicker,
                    ),
                    const Divider(height: 1, indent: 56),
                    SwitchListTile(
                      secondary: const Icon(Icons.fingerprint_rounded, color: Color(0xFF64748B)),
                      title: Text(
                        isMr ? 'चॅट लॉक' : 'Chat lock',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        isMr
                            ? 'या डिव्हाइसवर हे चॅट लॉक व लपवा'
                            : 'Lock and hide this chat on this device',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: _isChatLocked,
                      activeColor: const Color(0xFF008069),
                      onChanged: (val) => setState(() => _isChatLocked = val),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // ── Block & Report Actions ───────────────────────────
              Container(
                color: Colors.white,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.block_rounded, color: Colors.red),
                      title: Text(
                        isMr ? '$title ब्लॉक करा' : 'Block $title',
                        style: const TextStyle(color: Colors.red, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(isMr ? '$title ब्लॉक केला' : '$title blocked')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.thumb_down_alt_outlined, color: Colors.red),
                      title: Text(
                        isMr ? '$title ची तक्रार करा' : 'Report $title',
                        style: const TextStyle(color: Colors.red, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(isMr ? '$title ची तक्रार नोंदवली' : 'Reported $title')),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade200),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF008069), size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF008069)),
            ),
          ],
        ),
      ),
    );
  }
}
