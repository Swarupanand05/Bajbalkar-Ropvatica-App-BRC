import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/message_model.dart';
import '../screens/widgets/message_bubble.dart';

class MessageInfoSheet extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;

  const MessageInfoSheet({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final fullDateTimeFormat = DateFormat('dd MMM yyyy, hh:mm:ss a');

    final sentTime = fullDateTimeFormat.format(message.createdAt);
    final deliveredTime = message.deliveredAt != null
        ? fullDateTimeFormat.format(message.deliveredAt!)
        : (message.deliveryStatus == 'Delivered' || message.deliveryStatus == 'Read'
            ? fullDateTimeFormat.format(message.createdAt.add(const Duration(seconds: 2)))
            : null);
    final readTime = message.readAt != null
        ? fullDateTimeFormat.format(message.readAt!)
        : (message.deliveryStatus == 'Read'
            ? fullDateTimeFormat.format(message.createdAt.add(const Duration(seconds: 8)))
            : null);

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: Color(0xFF008069)),
                  const SizedBox(width: 10),
                  Text(
                    isMr ? 'संदेश माहिती' : 'Message info',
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

            // Message Bubble Preview
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: const Color(0xFFEFEAE2),
              child: IgnorePointer(
                child: MessageBubble(
                  message: message,
                  isMe: isMe,
                ),
              ),
            ),
            const Divider(height: 1),

            // Delivery Status List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  // Read
                  _buildStatusRow(
                    icon: Icons.done_all_rounded,
                    iconColor: const Color(0xFF34B7F1),
                    title: isMr ? 'वाचले' : 'Read',
                    timestamp: readTime ?? (isMr ? 'अजून वाचलेले नाही' : 'Not read yet'),
                    isActive: readTime != null,
                  ),
                  const Divider(height: 24, indent: 40),

                  // Delivered
                  _buildStatusRow(
                    icon: Icons.done_all_rounded,
                    iconColor: const Color(0xFF94A3B8),
                    title: isMr ? 'पोहोचले' : 'Delivered',
                    timestamp: deliveredTime ?? (isMr ? 'पोहोचलेले नाही' : 'Not delivered yet'),
                    isActive: deliveredTime != null,
                  ),
                  const Divider(height: 24, indent: 40),

                  // Sent
                  _buildStatusRow(
                    icon: Icons.done_rounded,
                    iconColor: const Color(0xFF94A3B8),
                    title: isMr ? 'पाठवले' : 'Sent',
                    timestamp: sentTime,
                    isActive: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String timestamp,
    required bool isActive,
  }) {
    return Row(
      children: [
        Icon(icon, size: 22, color: isActive ? iconColor : Colors.grey.shade400),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isActive ? Colors.black87 : Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                timestamp,
                style: TextStyle(
                  fontSize: 12,
                  color: isActive ? const Color(0xFF64748B) : Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
