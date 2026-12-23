import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/message_model.dart';

class MessageReactionsSheet extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;

  const MessageReactionsSheet({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    isMr ? 'प्रतिक्रिया' : 'Reactions',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (message.reactions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isMr ? 'कोणतीही प्रतिक्रिया नाही' : 'No reactions yet',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: message.reactions.length,
                itemBuilder: (ctx, i) {
                  final reaction = message.reactions[i];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      child: Text(reaction, style: const TextStyle(fontSize: 22)),
                    ),
                    title: Text(
                      isMe ? (isMr ? 'तुम्ही' : 'You') : (isMr ? 'शेतकरी / तज्ज्ञ' : 'Farmer / Consultant'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      isMr ? 'प्रतिक्रिया दिली' : 'Reacted',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    trailing: Text(
                      reaction,
                      style: const TextStyle(fontSize: 24),
                    ),
                  );
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
