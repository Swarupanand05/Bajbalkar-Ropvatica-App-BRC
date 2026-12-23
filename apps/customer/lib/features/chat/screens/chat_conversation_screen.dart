import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import '../../../../core/services/chat_media_service.dart';
import '../../../../core/services/phone_contact_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/message_model.dart';
import '../state/chat_notifier.dart';
import '../widgets/message_info_sheet.dart';
import '../widgets/disappearing_timer_sheet.dart';
import 'widgets/message_bubble.dart';
import 'widgets/attachment_picker_sheet.dart';
import 'widgets/voice_record_bar.dart';
import '../../calling/screens/call_screen.dart';
import '../../calling/state/call_notifier.dart';
import '../../advisory/screens/new_consultation_screen.dart';
import 'contact_info_screen.dart';
import '../../groups/screens/group_info_screen.dart';
import '../../groups/state/group_notifier.dart';

class ChatConversationScreen extends StatefulWidget {
  final ConversationSummary conversation;

  const ChatConversationScreen({super.key, required this.conversation});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ChatMediaService _mediaService = ChatMediaService();
  bool _isRecording = false;
  bool _hasText = false;
  bool _isSearching = false;
  bool _showEmojiPicker = false;
  bool _isAiThinking = false;
  List<ChatMessage> _searchResults = [];
  ChatMessage? _replyingTo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatNotifier>().selectConversation(widget.conversation.id, summary: widget.conversation);
      _fetchPeerPresence();
      if (widget.conversation.type == 'Group') {
        context.read<GroupNotifier>().fetchGroupDetails(widget.conversation.id);
      }
    });
    _inputController.addListener(() {
      final hasText = _inputController.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() => _hasText = hasText);
      }
    });
  }

  Future<void> _fetchPeerPresence() async {
    if (widget.conversation.type == 'Direct') {
      try {
        final chat = context.read<ChatNotifier>();
        final res = await chat.apiClient.get(ApiEndpoints.userPresence(widget.conversation.id));
        if (res.statusCode == 200 && res.data is Map && mounted) {
          final isOnline = res.data['isOnline'] == true;
          DateTime? lastSeen;
          if (res.data['lastSeenAt'] != null) {
            lastSeen = DateTime.tryParse(res.data['lastSeenAt'].toString());
          }
          // Seed ChatNotifier's presence cache so all listeners benefit
          chat.seedPeerPresence(widget.conversation.id, isOnline: isOnline, lastSeenAt: lastSeen);
        }
      } catch (_) {}
    }
  }

  String _formatPresenceStatus(
    bool isTyping,
    bool isMr, {
    required bool peerIsOnline,
    required DateTime? peerLastSeenAt,
  }) {
    if (isTyping) {
      return isMr ? 'टाईप करत आहे...' : 'typing...';
    }
    if (widget.conversation.type != 'Direct') {
      return isMr ? 'समुदाय' : 'group';
    }
    if (peerIsOnline) {
      return isMr ? 'ऑनलाइन' : 'Online';
    }
    if (peerLastSeenAt != null) {
      final now = DateTime.now();
      final seen = peerLastSeenAt.toLocal();
      final isToday = seen.year == now.year && seen.month == now.month && seen.day == now.day;
      final hour = seen.hour % 12 == 0 ? 12 : seen.hour % 12;
      final amPm = seen.hour >= 12 ? 'PM' : 'AM';
      final minute = seen.minute.toString().padLeft(2, '0');
      final timeStr = '$hour:$minute $amPm';

      if (isToday) {
        return isMr ? 'शेवटचे पाहिले आज $timeStr' : 'last seen today at $timeStr';
      }
      final dateStr = '${seen.day}/${seen.month}';
      return isMr ? 'शेवटचे पाहिले $dateStr $timeStr' : 'last seen $dateStr at $timeStr';
    }
    return isMr ? 'ऑफलाइन' : 'Offline';
  }

  @override
  void dispose() {
    _inputController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showMessageOptions(ChatMessage msg, bool isMe) {
    if (msg.isDeleted) return;
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ...['👍', '❤️', '😂', '😮', '😢', '🙏'].map((emoji) {
                    return InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        context.read<ChatNotifier>().addReaction(msg.id, emoji);
                      },
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
                    );
                  }),
                  // + Full Emoji Palette Button
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _showFullEmojiReactionPicker(msg);
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.add_rounded, color: Color(0xFF64748B), size: 22),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Color(0xFF008069)),
              title: Text(isMr ? 'संदेश माहिती' : 'Message info'),
              onTap: () {
                Navigator.pop(ctx);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => MessageInfoSheet(message: msg, isMe: isMe),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.reply_rounded, color: Color(0xFF008069)),
              title: Text(isMr ? 'उत्तर द्या' : 'Reply'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _replyingTo = msg);
              },
            ),
            ListTile(
              leading: const Icon(Icons.forward_rounded, color: Color(0xFF008069)),
              title: Text(isMr ? 'पुढे पाठवा' : 'Forward'),
              onTap: () {
                Navigator.pop(ctx);
                _showForwardDialog(msg);
              },
            ),
            if (msg.text != null && msg.text!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: Text(isMr ? 'मजकूर कॉपी करा' : 'Copy'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: msg.text!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isMr ? 'मेसेज क्लिपबोर्डवर कॉपी केला' : 'Message copied to clipboard')),
                  );
                },
              ),
            ListTile(
              leading: Icon(
                msg.isStarred ? Icons.star_rounded : Icons.star_border_rounded,
                color: Colors.amber,
              ),
              title: Text(msg.isStarred
                  ? (isMr ? 'स्टार काढा' : 'Unstar')
                  : (isMr ? 'स्टार करा' : 'Star')),
              onTap: () {
                Navigator.pop(ctx);
                context.read<ChatNotifier>().toggleStarMessage(msg.id);
              },
            ),
            if (msg.expiresAt != null)
              ListTile(
                leading: Icon(
                  msg.isKept ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: const Color(0xFF008069),
                ),
                title: Text(msg.isKept
                    ? (isMr ? 'चॅटमधून काढा (अनकीप)' : 'Unkeep from chat')
                    : (isMr ? 'चॅटमध्ये ठेवा (कीप)' : 'Keep in chat')),
                subtitle: Text(
                  isMr ? 'हा संदेश आपोआप नाहीसा होणार नाही' : 'Prevent this message from disappearing',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  context.read<ChatNotifier>().toggleKeepMessage(msg);
                },
              ),
            if (isMe && msg.text != null && msg.text!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Color(0xFF008069)),
                title: Text(isMr ? 'मेसेज संपादित करा' : 'Edit message'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditDialog(msg);
                },
              ),
            if (!isMe && widget.conversation.type != 'Group')
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF008069)),
                title: Text(isMr ? 'संपर्क सेव्ह करा' : 'Save Contact'),
                subtitle: Text(isMr ? 'थेट फोनच्या कॉन्टॅक्ट्समध्ये साठवा' : 'Save to phone address book', style: const TextStyle(fontSize: 11)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final name = widget.conversation.title;
                  final phone = widget.conversation.participantPhone ?? '';
                  final success = await PhoneContactService.saveContactDirect(
                    name: name,
                    phone: phone,
                    userId: widget.conversation.participantId,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? (isMr ? 'संपर्क फोनमध्ये सेव्ह झाला: $name' : 'Contact saved to phone: $name')
                            : (isMr ? 'संपर्क सेव्ह करता आला नाही' : 'Could not save contact'),
                      ),
                      backgroundColor: success ? const Color(0xFF16A34A) : Colors.red,
                    ),
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: Text(isMr ? 'हटवा' : 'Delete', style: const TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _showDeleteDialog(msg, isMe);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showFullEmojiReactionPicker(ChatMessage msg) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SizedBox(
        height: 300,
        child: EmojiPicker(
          onEmojiSelected: (category, emoji) {
            Navigator.pop(ctx);
            context.read<ChatNotifier>().addReaction(msg.id, emoji.emoji);
          },
          config: const Config(
            height: 300,
            checkPlatformCompatibility: true,
            emojiViewConfig: EmojiViewConfig(
              columns: 7,
              emojiSizeMax: 28,
              backgroundColor: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _showEditDialog(ChatMessage msg) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final editCtrl = TextEditingController(text: msg.text);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'मेसेज संपादित करा' : 'Edit message'),
        content: TextField(
          controller: editCtrl,
          autofocus: true,
          maxLines: null,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF008069),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final newText = editCtrl.text.trim();
              if (newText.isNotEmpty && newText != msg.text) {
                context.read<ChatNotifier>().editMessage(msg.id, newText);
              }
              Navigator.pop(ctx);
            },
            child: Text(isMr ? 'जतन करा' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(ChatMessage msg, bool isMe) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'मेसेज हटवायचा आहे का?' : 'Delete message?'),
        content: Text(isMr ? 'हा मेसेज डिलीट करायचा आहे का?' : 'Do you want to delete this message?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<ChatNotifier>().deleteMessage(msg.id, forEveryone: false);
            },
            child: Text(isMr ? 'माझ्यासाठी हटवा' : 'Delete for me'),
          ),
          if (isMe)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.read<ChatNotifier>().deleteMessage(msg.id, forEveryone: true);
              },
              child: Text(isMr ? 'सर्वांसाठी हटवा' : 'Delete for everyone', style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }

  void _showForwardDialog(ChatMessage msg) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final chat = context.read<ChatNotifier>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.forward_rounded, color: Color(0xFF008069)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(isMr ? 'पुढे पाठवा' : 'Forward to', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: chat.conversations.isEmpty
                  ? Center(child: Text(isMr ? 'कोणतेही संभाषण नाही' : 'No conversations'))
                  : ListView.builder(
                      controller: scrollCtrl,
                      itemCount: chat.conversations.length,
                      itemBuilder: (_, i) {
                        final conv = chat.conversations[i];
                        if (conv.id == widget.conversation.id) return const SizedBox.shrink();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE8F5E9),
                            child: Text(
                              conv.title.isNotEmpty ? conv.title[0].toUpperCase() : '?',
                              style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(conv.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                          onTap: () {
                            Navigator.pop(ctx);
                            chat.forwardMessage(msg, conv.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(isMr ? '${conv.title} यांना मेसेज पाठवला' : 'Message forwarded to ${conv.title}')),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContactPickerToShare() async {
    final chatNotifier = context.read<ChatNotifier>();
    List<dynamic> contacts = [];
    try {
      final res = await chatNotifier.apiClient.get(ApiEndpoints.userContacts);
      if (res.statusCode == 200 && res.data is List) {
        contacts = res.data;
      }
    } catch (_) {}

    if (!mounted) return;

    if (contacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('शेअर करण्यासाठी कोणताही संपर्क उपलब्ध नाही')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.85,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.person_pin_rounded, color: Color(0xFF008069)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.read<AuthNotifier>().currentLanguage == 'mr' ? 'संपर्क शेअर करा' : 'Share Contact',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: contacts.length,
                itemBuilder: (_, i) {
                  final c = contacts[i];
                  final name = c['displayName']?.toString() ?? c['name']?.toString() ?? 'Contact';
                  final phone = c['phoneNumber']?.toString() ?? c['phone']?.toString() ?? '';
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(phone, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                    onTap: () {
                      Navigator.pop(ctx);
                      _handleContactAttachment(name, phone);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendTextMessage() {
    final rawText = _inputController.text.trim();
    if (rawText.isEmpty) return;

    final isAiChat = widget.conversation.id == 'agri_ai_copilot';
    final hasAiMention = rawText.toUpperCase().contains('@AI') || isAiChat;

    final chat = context.read<ChatNotifier>();
    chat.sendTextMessage(rawText, replyTo: _replyingTo);
    _inputController.clear();
    chat.stopTyping();
    setState(() {
      _replyingTo = null;
      _hasText = false;
    });

    if (hasAiMention) {
      _processAiResponse(rawText);
    }
  }

  Future<void> _processAiResponse(String userPrompt) async {
    setState(() => _isAiThinking = true);
    final chat = context.read<ChatNotifier>();
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    try {
      final cleanPrompt = userPrompt.replaceAll(RegExp(r'@AI', caseSensitive: false), '').trim();
      final res = await chat.apiClient.post(
        ApiEndpoints.botChat,
        data: {
          'message': cleanPrompt.isNotEmpty ? cleanPrompt : userPrompt,
          'phoneNumber': '+919822012345',
        },
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200 && res.data != null) {
        final replyText = res.data['replyText']?.toString() ??
            res.data['message']?.toString() ??
            res.data['reply']?.toString() ??
            res.data.toString();
        if (replyText.isNotEmpty) {
          _publishAiMessage(replyText);
          return;
        }
      }
    } catch (_) {}

    // Resilient local Marathi/English agronomist intelligence fallback
    final lower = userPrompt.toLowerCase();
    ChatMessage aiMessage;

    final isPestOrDisease = lower.contains('करपा') ||
        lower.contains('तेल्या') ||
        lower.contains('रोग') ||
        lower.contains('कीड') ||
        lower.contains('औषध') ||
        lower.contains('फवार') ||
        lower.contains('blight') ||
        lower.contains('pomegranate') ||
        lower.contains('tomato') ||
        lower.contains('disease') ||
        lower.contains('spray') ||
        lower.contains('डाळिंब') ||
        lower.contains('टोमॅटो');

    if (isPestOrDisease) {
      final isPomegranate = lower.contains('डाळिंब') || lower.contains('तेल्या') || lower.contains('pomegranate');
      final crop = isPomegranate ? (isMr ? 'डाळिंब' : 'Pomegranate') : (isMr ? 'टोमॅटो' : 'Tomato');
      final diagnosis = isPomegranate
          ? (isMr ? 'जिवाणूजन्य तेलकट डाग (तेल्या)' : 'Bacterial Blight (Xanthomonas axonopodis)')
          : (isMr ? 'लवकर येणारा करपा व पाने पिवळी पडणे' : 'Early Blight (Alternaria solani)');
      final chemical = isPomegranate
          ? (isMr
              ? 'कॉपर ऑक्सिक्लोराईड (COC 50% WP) २.५ ग्रॅम + स्ट्रेप्टोसायक्लिन ०.५ ग्रॅम प्रति लिटर पाणी'
              : 'Copper Oxychloride (50% WP) 2.5g + Streptocycline 0.5g per Litre water')
          : (isMr
              ? 'मँकोझेब ७५% WP २.५ ग्रॅम प्रति लिटर पाणी'
              : 'Mancozeb 75% WP @ 2.5g per Litre water');
      final bio = isPomegranate
          ? (isMr ? 'स्यूडोमोनास फ्लुरोसेन्स ५ मिली प्रति लिटर किंवा ट्रायकोडर्मा ५ ग्रॅम' : 'Pseudomonas fluorescens 5ml/L or Trichoderma 5g/L')
          : (isMr ? 'निंबोळी अर्क १०,००० ppm २ मिली प्रति लिटर' : 'Neem Oil (10,000 ppm) 2ml per Litre');
      final advice = isMr
          ? 'फवारणी नेहमी सकाळी ९ च्या आत किंवा ऊन कमी झाल्यावर संध्याकाळी करावी. स्टिकर अवश्य वापरावे.'
          : 'Spray before 9 AM or during late afternoon. Always mix an agricultural spreader/sticker.';

      final prescriptionData = {
        'crop': crop,
        'diagnosis': diagnosis,
        'chemicalTreatment': chemical,
        'bioAlternative': bio,
        'applicationAdvice': advice,
        'prescribedBy': isMr ? 'डॉ. बजबळकर (वरिष्ठ कृषी तज्ज्ञ)' : 'Dr. Bajbalkar (Senior Agronomist)',
      };

      aiMessage = ChatMessage(
        id: 'ai_rx_${DateTime.now().millisecondsSinceEpoch}',
        clientMessageId: 'ai_rx_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: widget.conversation.id,
        senderId: 'agri_ai_copilot',
        type: ChatMessageType.prescription,
        text: jsonEncode(prescriptionData),
        deliveryStatus: 'Read',
        createdAt: DateTime.now(),
      );
    } else {
      final replyText = isMr
          ? 'नमस्कार! बजबळकर कृषी AI मित्र: आपल्या पिकाच्या निरोगी वाढीसाठी १९:१९:१९ विद्राव्य खत ५ ग्रॅम प्रति लिटर पाण्यातून ठिबकद्वारे किंवा फवारणीने द्यावे. पिकावर कोणतीही कीड किंवा डाग दिसल्यास फोटो पाठवा किंवा तपशील सांगा.'
          : 'Hello from BRC Agri AI Copilot! For balanced vegetative crop growth, apply 19:19:19 water-soluble fertilizer at 5g/L via drip or foliar spray. If you observe any pest spots or wilting, send a photo for instant diagnosis.';

      aiMessage = ChatMessage(
        id: 'ai_txt_${DateTime.now().millisecondsSinceEpoch}',
        clientMessageId: 'ai_txt_${DateTime.now().millisecondsSinceEpoch}',
        conversationId: widget.conversation.id,
        senderId: 'agri_ai_copilot',
        type: ChatMessageType.text,
        text: replyText,
        deliveryStatus: 'Read',
        createdAt: DateTime.now(),
      );
    }

    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() => _isAiThinking = false);
      await chat.addReceivedMessage(aiMessage);
    }
  }

  Future<void> _publishAiMessage(String text) async {
    final chat = context.read<ChatNotifier>();
    final aiMessage = ChatMessage(
      id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
      clientMessageId: 'ai_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: widget.conversation.id,
      senderId: 'agri_ai_copilot',
      type: ChatMessageType.text,
      text: text,
      deliveryStatus: 'Read',
      createdAt: DateTime.now(),
    );
    if (mounted) {
      setState(() => _isAiThinking = false);
      await chat.addReceivedMessage(aiMessage);
    }
  }

  Future<void> _handleFileAttachment(File file, ChatMessageType type, {bool isViewOnce = false}) async {
    final chat = context.read<ChatNotifier>();
    final mediaTypeName = type == ChatMessageType.audio
        ? 'audio'
        : (type == ChatMessageType.video ? 'video' : (type == ChatMessageType.document ? 'document' : 'image'));

    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMr ? 'मीडिया अपलोड होत आहे...' : 'Uploading media...'),
        duration: const Duration(seconds: 2),
      ),
    );

    final uploaded = await _mediaService.uploadFile(
      file,
      mediaType: mediaTypeName,
      token: chat.storage.accessToken,
    );

    await chat.sendMediaMessage(
      conversationId: widget.conversation.id,
      type: type,
      mediaStorageKey: uploaded?.storageKey,
      mediaFileName: uploaded?.fileName ?? file.path.split(Platform.pathSeparator).last,
      mediaMimeType: uploaded?.mimeType,
      mediaSize: uploaded?.size ?? (await file.length()),
      isViewOnce: isViewOnce,
      localFilePath: file.path,
    );
    setState(() => _replyingTo = null);
  }

  Future<void> _previewAndSendMedia(File file, ChatMessageType type) async {
    if (type != ChatMessageType.image && type != ChatMessageType.video) {
      _handleFileAttachment(file, type);
      return;
    }

    bool isViewOnce = false;
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.85,
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                        const Spacer(),
                        Text(
                          isMr ? 'मीडिया पूर्वावलोकन' : 'Media Preview',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const Spacer(),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  // Media preview container
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: type == ChatMessageType.image
                            ? Image.file(file, fit: BoxFit.contain)
                            : const Center(
                                child: Icon(Icons.videocam_rounded, size: 80, color: Colors.white70),
                              ),
                      ),
                    ),
                  ),
                  // Bottom bar with View Once toggle and Send button
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    color: Colors.black87,
                    child: Row(
                      children: [
                        // View Once circled (1) button
                        InkWell(
                          onTap: () {
                            setModalState(() => isViewOnce = !isViewOnce);
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isViewOnce ? const Color(0xFF008069) : Colors.white12,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isViewOnce ? const Color(0xFF25D366) : Colors.white38,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.looks_one_rounded,
                                  size: 18,
                                  color: isViewOnce ? Colors.white : Colors.white70,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isMr ? 'एकदाच पहा' : 'View once',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isViewOnce ? Colors.white : Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Send button
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFF008069),
                          child: IconButton(
                            icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _handleFileAttachment(file, type, isViewOnce: isViewOnce);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleLocationAttachment() async {
    final chat = context.read<ChatNotifier>();
    final loc = await _mediaService.getCurrentLocation();
    if (!mounted) return;
    if (loc != null) {
      await chat.sendMediaMessage(
        conversationId: widget.conversation.id,
        type: ChatMessageType.location,
        latitude: loc.lat,
        longitude: loc.lng,
        locationAddress: loc.address,
      );
    } else {
      final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isMr ? 'कृपया GPS चालू करून परवानगी द्या' : 'Please enable GPS location permission')),
      );
    }
  }

  Future<void> _handleContactAttachment(String name, String phone) async {
    final chat = context.read<ChatNotifier>();
    await chat.sendMediaMessage(
      conversationId: widget.conversation.id,
      type: ChatMessageType.contact,
      contactName: name,
      contactPhone: phone,
    );
  }

  Future<void> _handleAudioAttachment(String path, int durationSeconds) async {
    if (path.isEmpty) return;
    final file = File(path);
    if (!file.existsSync()) return;

    final chat = context.read<ChatNotifier>();
    final uploaded = await _mediaService.uploadFile(
      file,
      mediaType: 'audio',
      token: chat.storage.accessToken,
    );

    await chat.sendMediaMessage(
      conversationId: widget.conversation.id,
      type: ChatMessageType.audio,
      mediaStorageKey: uploaded?.storageKey,
      mediaFileName: uploaded?.fileName ?? 'voice_note.m4a',
      mediaMimeType: uploaded?.mimeType ?? 'audio/mp4',
      mediaSize: uploaded?.size ?? (await file.length()),
      audioDurationSeconds: durationSeconds,
    );
    setState(() => _replyingTo = null);
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatNotifier>();
    final call = context.watch<CallNotifier>();
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFEFEAE2),
      appBar: _isSearching
          ? AppBar(
              backgroundColor: const Color(0xFF008069),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  setState(() {
                    _isSearching = false;
                    _searchResults = [];
                    _searchController.clear();
                  });
                },
              ),
              title: TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search in chat...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (query) {
                  setState(() {
                    _searchResults = context
                        .read<ChatNotifier>()
                        .searchMessagesInConv(widget.conversation.id, query);
                  });
                },
              ),
            )
          : AppBar(
              backgroundColor: const Color(0xFF008069),
              titleSpacing: 0,
              title: InkWell(
                onTap: () {
                  if (widget.conversation.type == 'Group') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GroupInfoScreen(conversation: widget.conversation),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ContactInfoScreen(conversation: widget.conversation),
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'avatar_${widget.conversation.id}',
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            widget.conversation.type == 'Group' ? Icons.group : Icons.person,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    widget.conversation.title,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (chat.getDisappearingTimer(widget.conversation.id) != 'off') ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.timer_outlined, size: 14, color: Colors.white70),
                                ],
                              ],
                            ),
                            if (widget.conversation.type == 'Group')
                              Builder(builder: (ctx) {
                                final grp = ctx.watch<GroupNotifier>().getGroup(widget.conversation.id);
                                final count = grp?.activeParticipants.length ?? 0;
                                return Text(
                                  count > 0
                                      ? (isMr ? '$count सदस्य' : '$count participants')
                                      : (isMr ? 'ग्रुप माहिती पाहण्यासाठी टॅप करा' : 'Tap here for group info'),
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                );
                              })
                            else
                              Builder(builder: (_) {
                                final presence = chat.getPeerPresence(widget.conversation.id);
                                return Text(
                                  _formatPresenceStatus(
                                    chat.isTyping,
                                    isMr,
                                    peerIsOnline: presence.isOnline,
                                    peerLastSeenAt: presence.lastSeenAt,
                                  ),
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                );
                              }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
          // Audio Call button
          IconButton(
            icon: const Icon(Icons.call_rounded, color: Colors.white),
            tooltip: 'Voice Call',
            onPressed: () {
              call.initiateCall(receiverId: widget.conversation.id, isVideo: false);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CallScreen(isVideo: false)),
              );
            },
          ),
          // Video Call button
          IconButton(
            icon: const Icon(Icons.videocam_rounded, color: Colors.white),
            tooltip: 'Video Call',
            onPressed: () {
              call.initiateCall(receiverId: widget.conversation.id, isVideo: true);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CallScreen(isVideo: true)),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (val) async {
              final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
              if (val == 'contact') {
                if (widget.conversation.type == 'Group') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GroupInfoScreen(conversation: widget.conversation),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ContactInfoScreen(conversation: widget.conversation),
                    ),
                  );
                }
              } else if (val == 'exit_group') {
                final currentUserId = context.read<AuthNotifier>().user?.id ?? '';
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(isMr ? 'ग्रुपमधून बाहेर पडायचे का?' : 'Exit group?'),
                    content: Text(isMr
                        ? 'तुम्ही या ग्रुपमधून बाहेर पडल्यानंतर मेसेज पाठवू शकणार नाही.'
                        : 'Only group admins will be notified that you left the group.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isMr ? 'रद्द करा' : 'Cancel')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(isMr ? 'बाहेर पडा' : 'Exit Group', style: const TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await context.read<GroupNotifier>().leaveGroup(widget.conversation.id, currentUserId);
                  if (mounted) setState(() {});
                }
              } else if (val == 'search') {
                setState(() => _isSearching = true);
              } else if (val == 'mute') {
                context.read<ChatNotifier>().toggleMute(widget.conversation.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(context.read<ChatNotifier>().isMuted(widget.conversation.id)
                        ? (isMr ? 'सूचना म्यूट केल्या' : 'Notifications muted')
                        : (isMr ? 'सूचना चालू केल्या' : 'Notifications unmuted')),
                  ),
                );
              } else if (val == 'clear') {
                showDialog(
                  context: context,
                  builder: (diagCtx) => AlertDialog(
                    title: Text(isMr ? 'चॅट साफ करायचे?' : 'Clear chat?'),
                    content: Text(isMr
                        ? 'या संभाषणातील सर्व संदेश हटवले जातील.'
                        : 'All messages in this chat will be cleared.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(diagCtx),
                        child: Text(isMr ? 'रद्द करा' : 'Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(diagCtx);
                          context.read<ChatNotifier>().clearConversationMessages(widget.conversation.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(isMr ? 'चॅट साफ केले' : 'Chat cleared')),
                          );
                        },
                        child: Text(isMr ? 'साफ करा' : 'Clear', style: const TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              } else if (val == 'delete') {
                showDialog(
                  context: context,
                  builder: (diagCtx) => AlertDialog(
                    title: Text(isMr ? 'चॅट हटवायचे?' : 'Delete chat?'),
                    content: Text(isMr
                        ? 'हे संभाषण आणि सर्व संदेश कायमचे हटवले जातील.'
                        : 'This chat and all its messages will be permanently deleted.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(diagCtx),
                        child: Text(isMr ? 'रद्द करा' : 'Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(diagCtx);
                          context.read<ChatNotifier>().deleteConversation(widget.conversation.id);
                          Navigator.pop(context);
                        },
                        child: Text(isMr ? 'हटवा' : 'Delete', style: const TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              } else if (val == 'disappearing_timer') {
                final currentTimer = context.read<ChatNotifier>().getDisappearingTimer(widget.conversation.id);
                final result = await DisappearingTimerSheet.show(
                  context,
                  currentTimer: currentTimer,
                  isMr: isMr,
                  conversationTitle: widget.conversation.title,
                );
                if (result != null && mounted) {
                  await context.read<ChatNotifier>().setDisappearingTimer(widget.conversation.id, result);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result == 'off'
                          ? (isMr ? 'गायब होणारे संदेश बंद केले' : 'Disappearing messages turned off')
                          : '${isMr ? "संदेश" : "Messages"} ${disappearingTimerLabel(result, isMr: isMr)} ${isMr ? "नंतर गायब होतील" : "after sending"}'),
                      backgroundColor: const Color(0xFF008069),
                    ),
                  );
                }
              }
            },
            itemBuilder: (context) {
              final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
              final isMuted = context.read<ChatNotifier>().isMuted(widget.conversation.id);
              final currentTimer = context.read<ChatNotifier>().getDisappearingTimer(widget.conversation.id);
              final hasTimer = currentTimer != 'off';
              final isGroup = widget.conversation.type == 'Group';
              final currentUserId = context.read<AuthNotifier>().user?.id ?? '';
              final group = isGroup ? context.watch<GroupNotifier>().getGroup(widget.conversation.id) : null;
              final isGroupActive = group != null && group.isUserActive(currentUserId);

              return [
                PopupMenuItem(
                  value: 'contact',
                  child: Text(isGroup ? (isMr ? 'ग्रुप माहिती' : 'Group info') : (isMr ? 'संपर्क पहा' : 'View contact')),
                ),
                PopupMenuItem(value: 'search', child: Text(isMr ? 'चॅटमध्ये शोधा' : 'Search in chat')),
                PopupMenuItem(value: 'mute', child: Text(isMuted ? (isMr ? 'अनम्यूट करा' : 'Unmute') : (isMr ? 'म्यूट करा' : 'Mute'))),
                PopupMenuItem(
                  value: 'disappearing_timer',
                  child: Row(
                    children: [
                      const Text('⏱', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Text(isMr ? 'गायब होणारे संदेश' : 'Disappearing messages'),
                      if (hasTimer) ...[const SizedBox(width: 4), const Icon(Icons.circle, color: Color(0xFF008069), size: 8)],
                    ],
                  ),
                ),
                PopupMenuItem(value: 'clear', child: Text(isMr ? 'चॅट साफ करा' : 'Clear chat')),
                if (isGroup && isGroupActive)
                  PopupMenuItem(
                    value: 'exit_group',
                    child: Text(isMr ? 'ग्रुपमधून बाहेर पडा' : 'Exit group', style: const TextStyle(color: Colors.red)),
                  ),
                if (!isGroup || !isGroupActive)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(isGroup ? (isMr ? 'ग्रुप हटवा' : 'Delete group') : (isMr ? 'चॅट हटवा' : 'Delete chat'),
                        style: const TextStyle(color: Colors.red)),
                  ),
              ];
            },

          ),
        ],
      ),
      body: Column(
        children: [
          // Disappearing timer countdown banner
          Builder(builder: (context) {
            final chat2 = context.watch<ChatNotifier>();
            final timerVal = chat2.getDisappearingTimer(widget.conversation.id);
            final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
            if (timerVal == 'off') return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              color: const Color(0xFFFFF8E1),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('⏱', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Text(
                    '${isMr ? "संदेश" : "Messages"} ${disappearingTimerLabel(timerVal, isMr: isMr)} ${isMr ? "नंतर गायब होतात" : "after sending"}',
                    style: const TextStyle(
                      color: Color(0xFF7B5800),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
          // Message List
          Expanded(
            child: Builder(
              builder: (context) {
                final displayMessages = _isSearching && _searchController.text.isNotEmpty ? _searchResults : chat.activeMessages;
                return ListView.builder(
                  reverse: true,
                  itemCount: displayMessages.length,
                  itemBuilder: (context, index) {
                    final msg = displayMessages[index];
                    final isMe = msg.senderId == chat.currentUserId;
                    return Dismissible(
                      key: Key('msg_${msg.id}'),
                      direction: DismissDirection.startToEnd,
                      confirmDismiss: (direction) async {
                        HapticFeedback.lightImpact();
                        setState(() => _replyingTo = msg);
                        return false; // Retain message in list
                      },
                      background: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFF008069),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.reply_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                      child: MessageBubble(
                        message: msg,
                        isMe: isMe,
                        onReactionSelected: (emoji) => chat.addReaction(msg.id, emoji),
                        onLongPress: () => _showMessageOptions(msg, isMe),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // ── Quoted Reply Banner ──
          if (_replyingTo != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: Colors.white,
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF008069),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _replyingTo!.senderId == chat.currentUserId ? 'You' : 'शेतकरी / तज्ज्ञ',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF008069)),
                        ),
                        Text(
                          _replyingTo!.text ?? 'Media attachment',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                    onPressed: () => setState(() => _replyingTo = null),
                  ),
                ],
              ),
            ),

          // ── @AI Mention Suggestion Banner or AI Thinking Indicator ──
          if (_isAiThinking)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF059669)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isMr ? 'बजबळकर कृषी AI मित्र विचार करत आहे...' : 'BRC Agri AI Copilot is thinking...',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                  ),
                ],
              ),
            )
          else if (widget.conversation.id == 'agri_ai_copilot' || _inputController.text.contains('@'))
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.psychology_rounded, size: 16, color: Color(0xFF059669)),
                      label: Text(
                        isMr ? '@AI कृषी मित्र विचारा' : '@AI Ask Copilot',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                      ),
                      backgroundColor: const Color(0xFFECFDF5),
                      side: const BorderSide(color: Color(0xFF10B981)),
                      onPressed: () {
                        if (!_inputController.text.contains('@AI')) {
                          _inputController.text = '@AI ${_inputController.text}';
                          _inputController.selection = TextSelection.fromPosition(
                            TextPosition(offset: _inputController.text.length),
                          );
                          setState(() => _hasText = true);
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      avatar: const Icon(Icons.medication_liquid_rounded, size: 16, color: Color(0xFF0284C7)),
                      label: Text(
                        isMr ? 'डाळिंब तेलकट डाग औषध' : 'Pomegranate Blight Spray',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0284C7)),
                      ),
                      backgroundColor: const Color(0xFFF0F9FF),
                      side: const BorderSide(color: Color(0xFF38BDF8)),
                      onPressed: () {
                        _inputController.text = '@AI डाळिंब तेलकट डाग (तेल्या) औषध व फवारणी प्रमाण सांगा';
                        setState(() => _hasText = true);
                      },
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      avatar: const Icon(Icons.eco_rounded, size: 16, color: Color(0xFF15803D)),
                      label: Text(
                        isMr ? 'टोमॅटो करपा सेंद्रिय उपाय' : 'Tomato Blight Bio Spray',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF15803D)),
                      ),
                      backgroundColor: const Color(0xFFF0FDF4),
                      side: const BorderSide(color: Color(0xFF86EFAC)),
                      onPressed: () {
                        _inputController.text = '@AI टोमॅटो करपा रोगावर जैविक फवारणी सांगा';
                        setState(() => _hasText = true);
                      },
                    ),
                  ],
                ),
              ),
            ),

          // ── Voice Recorder Bar OR Input Bar (with WhatsApp Group Restrictions) ──
          if (widget.conversation.type == 'Group' &&
              context.watch<GroupNotifier>().getGroup(widget.conversation.id) != null &&
              !context.watch<GroupNotifier>().getGroup(widget.conversation.id)!.isUserActive(context.watch<AuthNotifier>().user?.id ?? ''))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              color: const Color(0xFFF0F2F5),
              child: SafeArea(
                child: Text(
                  isMr
                      ? 'तुम्ही या ग्रुपचे सदस्य नसल्यामुळे मेसेज पाठवू शकत नाही.'
                      : "You can't send messages to this group because you're no longer a participant.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, height: 1.3),
                ),
              ),
            )
          else if (widget.conversation.type == 'Group' &&
              context.watch<GroupNotifier>().getGroup(widget.conversation.id) != null &&
              !context.watch<GroupNotifier>().getGroup(widget.conversation.id)!.canUserSendMessages(context.watch<AuthNotifier>().user?.id ?? ''))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
              color: const Color(0xFFF0F2F5),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFF64748B)),
                    const SizedBox(width: 8),
                    Text(
                      isMr ? 'फक्त अॅडमिन मेसेज पाठवू शकतात' : 'Only admins can send messages',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            )
          else if (_isRecording)
            VoiceRecordBar(
              onSendAudio: (path, durationSeconds) {
                setState(() => _isRecording = false);
                _handleAudioAttachment(path, durationSeconds);
              },
              onCancel: () {
                setState(() => _isRecording = false);
              },
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              color: Colors.transparent,
              child: SafeArea(
                child: Row(
                  children: [
                    // Text Box Container
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                _showEmojiPicker
                                    ? Icons.keyboard_rounded
                                    : Icons.emoji_emotions_outlined,
                                color: const Color(0xFF64748B),
                              ),
                              onPressed: () {
                                setState(() {
                                  _showEmojiPicker = !_showEmojiPicker;
                                  if (_showEmojiPicker) {
                                    FocusScope.of(context).unfocus();
                                  }
                                });
                              },
                            ),
                            Expanded(
                              child: TextField(
                                controller: _inputController,
                                minLines: 1,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                  hintText: 'Message...',
                                  hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                                ),
                                onChanged: (val) {
                                  setState(() => _hasText = val.trim().isNotEmpty);
                                  if (val.isNotEmpty) {
                                    chat.startTyping();
                                  } else {
                                    chat.stopTyping();
                                  }
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.attach_file_rounded, color: Color(0xFF64748B)),
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => AttachmentPickerSheet(
                                    onCameraTap: () async {
                                      final file = await _mediaService.pickFromCamera();
                                      if (file != null && mounted) {
                                        _previewAndSendMedia(file, ChatMessageType.image);
                                      }
                                    },
                                    onGalleryTap: () async {
                                      final file = await _mediaService.pickFromGallery();
                                      if (file != null && mounted) {
                                        _previewAndSendMedia(file, ChatMessageType.image);
                                      }
                                    },
                                    onDocumentTap: () async {
                                      final doc = await _mediaService.pickDocument();
                                      if (doc != null && doc.path != null && mounted) {
                                        _handleFileAttachment(File(doc.path!), ChatMessageType.document);
                                      }
                                    },
                                    onLocationTap: () async {
                                      _handleLocationAttachment();
                                    },
                                    onContactTap: () {
                                      _showContactPickerToShare();
                                    },
                                    onConsultTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                             if (!_hasText)
                              IconButton(
                                icon: const Icon(Icons.camera_alt_rounded, color: Color(0xFF64748B)),
                                onPressed: () async {
                                  final file = await _mediaService.pickFromCamera();
                                  if (file != null && mounted) {
                                    _previewAndSendMedia(file, ChatMessageType.image);
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Dynamic Mic / Send Morph Button
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (_hasText) {
                          _sendTextMessage();
                        } else {
                          setState(() => _isRecording = true);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        child: CircleAvatar(
                          backgroundColor: const Color(0xFF008069),
                          radius: 23,
                          child: Icon(
                            _hasText ? Icons.send_rounded : Icons.mic_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // ── Emoji Picker Panel ──
          if (_showEmojiPicker)
            SizedBox(
              height: 250,
              child: EmojiPicker(
                textEditingController: _inputController,
                onEmojiSelected: (category, emoji) {
                  setState(() => _hasText = _inputController.text.trim().isNotEmpty);
                },
                config: const Config(
                  height: 250,
                  checkPlatformCompatibility: true,
                  emojiViewConfig: EmojiViewConfig(
                    columns: 7,
                    emojiSizeMax: 28,
                    backgroundColor: Colors.white,
                  ),
                  categoryViewConfig: CategoryViewConfig(
                    initCategory: Category.RECENT,
                    indicatorColor: Color(0xFF008069),
                    iconColorSelected: Color(0xFF008069),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
