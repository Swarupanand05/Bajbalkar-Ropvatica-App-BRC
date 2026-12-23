import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/message_model.dart';
import '../state/chat_notifier.dart';
import 'chat_conversation_screen.dart';

class StarredMessagesScreen extends StatefulWidget {
  const StarredMessagesScreen({super.key});

  @override
  State<StarredMessagesScreen> createState() => _StarredMessagesScreenState();
}

class _StarredMessagesScreenState extends State<StarredMessagesScreen> {
  List<ChatMessage> _starredMessages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStarred();
  }

  Future<void> _loadStarred() async {
    setState(() => _isLoading = true);
    final msgs = await context.read<ChatNotifier>().fetchStarredMessages();
    if (mounted) {
      setState(() {
        _starredMessages = msgs;
        _isLoading = false;
      });
    }
  }

  void _unstarMessage(ChatMessage msg, bool isMr) {
    context.read<ChatNotifier>().toggleStarMessage(msg.id);
    setState(() {
      _starredMessages.removeWhere((m) => m.id == msg.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMr ? 'संदेश अनस्टार केला' : 'Message unstarred'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AuthNotifier>().currentLanguage;
    final isMr = lang == 'mr';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isMr ? 'तारांकित संदेश' : 'Starred messages',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (_starredMessages.isNotEmpty)
            IconButton(
              tooltip: isMr ? 'रीफ्रेश' : 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadStarred,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _starredMessages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: const Color(0xFF008069).withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.star_outline_rounded,
                            size: 48,
                            color: Color(0xFF008069),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          isMr ? 'कोणतेही तारांकित संदेश नाहीत' : 'No starred messages',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isMr
                              ? 'कोणत्याही संभाषणातील महत्त्वाचा संदेश दीर्घकाळ दाबून तारांकित करा जेणेकरून तो येथे सहज सापडेल.'
                              : 'Tap and hold any message in a chat to star it, so you can easily find it here later.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: _starredMessages.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final msg = _starredMessages[idx];
                    final chatNotifier = context.watch<ChatNotifier>();
                    final conv = chatNotifier.conversations.cast<ConversationSummary?>().firstWhere(
                          (c) => c?.id == msg.conversationId,
                          orElse: () => null,
                        );
                    final senderLabel = conv?.title ?? (isMr ? 'संभाषण' : 'Chat');
                    final timeStr = DateFormat('dd MMM, hh:mm a').format(msg.createdAt);

                    return Card(
                      elevation: 1.5,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          if (conv != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatConversationScreen(conversation: conv),
                              ),
                            );
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: const Color(0xFF008069).withOpacity(0.2),
                                    child: const Icon(
                                      Icons.person,
                                      size: 16,
                                      color: Color(0xFF008069),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      senderLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    timeStr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: const Icon(Icons.star, color: Colors.amber, size: 20),
                                    tooltip: isMr ? 'अनस्टार करा' : 'Unstar',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _unstarMessage(msg, isMr),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                msg.text ?? (isMr ? '[मीडिया संदेश]' : '[Media message]'),
                                style: const TextStyle(fontSize: 14, height: 1.3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
