import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/services/phone_contact_service.dart';
import '../../../auth/state/auth_notifier.dart';
import '../../models/message_model.dart';
import '../../state/chat_notifier.dart';
import '../../widgets/audio_waveform_player.dart';
import '../../widgets/message_reactions_sheet.dart';
import '../view_once_media_screen.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  final Function(String emoji)? onReactionSelected;
  final VoidCallback? onLongPress;
  final VoidCallback? onReplyTap;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.onReactionSelected,
    this.onLongPress,
    this.onReplyTap,
  });

  @override
  Widget build(BuildContext context) {
    bool isMr = true;
    try {
      final auth = Provider.of<AuthNotifier?>(context, listen: false);
      if (auth != null) isMr = auth.currentLanguage == 'mr';
    } catch (_) {
      isMr = true;
    }
    final timeStr = DateFormat('hh:mm a').format(message.createdAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isMe ? const Color(0xFFE7FFDB) : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(2),
              bottomRight: isMe ? const Radius.circular(2) : const Radius.circular(12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Deleted message state
              if (message.isDeleted) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.block_rounded, size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      'This message was deleted',
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ] else ...[
              // Forwarded label
              if (message.isForwarded)
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.reply_all_rounded, size: 13, color: Color(0xFF64748B)),
                      SizedBox(width: 4),
                      Text('Forwarded', style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),

              // 🤖 Agri AI Sender Badge
              if (message.senderId == 'agri_ai_copilot')
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF008069).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF008069).withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.psychology_rounded, size: 14, color: Color(0xFF008069)),
                            const SizedBox(width: 4),
                            Text(
                              isMr ? 'बजबळकर कृषी AI मित्र' : 'BRC Agri AI Copilot',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              // ── 1. Quoted Reply Preview Header ──
              if (message.replyTo != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(6),
                    border: const Border(
                      left: BorderSide(color: Color(0xFF008069), width: 4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.replyTo!.senderId == message.senderId ? 'You' : 'शेतकरी / तज्ज्ञ',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF008069),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message.replyTo!.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],

              // ── 2. Message Content Types ──
              // View-Once Capsule
              if (message.isViewOnce) ...[
                InkWell(
                  onTap: message.isOpened
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ViewOnceMediaScreen(message: message),
                            ),
                          );
                        },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: message.isOpened
                          ? Colors.grey.shade100
                          : (isMe ? const Color(0xFFD1FAD7) : const Color(0xFFE8F5E9)),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: message.isOpened
                            ? Colors.grey.shade300
                            : const Color(0xFF008069).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: message.isOpened ? Colors.grey : const Color(0xFF008069),
                              width: 1.5,
                            ),
                            color: message.isOpened
                                ? Colors.transparent
                                : const Color(0xFF008069).withValues(alpha: 0.1),
                          ),
                          child: Center(
                            child: Text(
                              '1',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: message.isOpened ? Colors.grey : const Color(0xFF008069),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.isOpened
                                  ? (isMr ? 'उघडले' : 'Opened')
                                  : (message.type == ChatMessageType.video
                                      ? (isMr ? 'व्हिडिओ (एकदाच पहा)' : 'Video (View once)')
                                      : (isMr ? 'फोटो (एकदाच पहा)' : 'Photo (View once)')),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                fontStyle: message.isOpened ? FontStyle.italic : FontStyle.normal,
                                color: message.isOpened ? Colors.grey.shade600 : Colors.black87,
                              ),
                            ),
                            if (!message.isOpened)
                              Text(
                                isMr ? 'पाहण्यासाठी टॅप करा' : 'Tap to view',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF008069)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Standard Image (non-view-once)
              if (!message.isViewOnce && message.type == ChatMessageType.image) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.grey.shade200,
                    child: Builder(
                      builder: (_) {
                        // 1. Check local file
                        if (message.mediaFileName != null && File(message.mediaFileName!).existsSync()) {
                          return Image.file(File(message.mediaFileName!), fit: BoxFit.cover, width: double.infinity, height: 200);
                        }
                        // 2. Check storage key / remote URL
                        if (message.mediaStorageKey != null && message.mediaStorageKey!.isNotEmpty) {
                          final url = message.mediaStorageKey!.startsWith('http')
                              ? message.mediaStorageKey!
                              : ApiEndpoints.mediaFile(message.mediaStorageKey!);
                          return CachedNetworkImage(
                            imageUrl: url,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: 200,
                            memCacheWidth: 600,
                            memCacheHeight: 400,
                            placeholder: (_, __) => const Center(
                              child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                            ),
                            errorWidget: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                            ),
                          );
                        }
                        // 3. Fallback placeholder
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(Icons.image, size: 54, color: Colors.grey),
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(isMr ? 'फोटो' : 'Photo', style: const TextStyle(color: Colors.white, fontSize: 11)),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Video
              if (!message.isViewOnce && message.type == ChatMessageType.video) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.black87,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (message.mediaStorageKey != null && message.mediaStorageKey!.isNotEmpty)
                          Positioned.fill(
                            child: CachedNetworkImage(
                              imageUrl: message.mediaStorageKey!.startsWith('http')
                                  ? message.mediaStorageKey!
                                  : ApiEndpoints.mediaFile(message.mediaStorageKey!),
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => const Center(
                                child: Icon(Icons.videocam_rounded, size: 48, color: Colors.white54),
                              ),
                            ),
                          ),
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                        ),
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.videocam_rounded, color: Colors.white, size: 12),
                                const SizedBox(width: 4),
                                Text(
                                  isMr ? 'व्हिडिओ' : 'Video',
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Voice Note / Audio Waveform
              if (message.type == ChatMessageType.audio) ...[
                AudioWaveformPlayer(
                  audioUrl: (message.mediaFileName != null && File(message.mediaFileName!).existsSync())
                      ? message.mediaFileName!
                      : (message.mediaStorageKey != null && message.mediaStorageKey!.isNotEmpty
                          ? (message.mediaStorageKey!.startsWith('http')
                              ? message.mediaStorageKey!
                              : ApiEndpoints.mediaFile(message.mediaStorageKey!))
                          : (message.text ?? '')),
                  durationSeconds: message.audioDurationSeconds ?? 15,
                  isSender: isMe,
                ),
                const SizedBox(height: 4),
              ],

              // Document / PDF
              if (message.type == ChatMessageType.document) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 24),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.mediaFileName ?? 'कृषी सल्ला अहवाल.pdf',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${((message.mediaSize ?? 1024000) / (1024 * 1024)).toStringAsFixed(1)} MB • PDF',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_downward_rounded, color: Color(0xFF008069), size: 20),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Location Card
              if (message.type == ChatMessageType.location) ...[
                Container(
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 120,
                        width: double.infinity,
                        color: Colors.teal.shade100,
                        child: const Center(
                          child: Icon(Icons.location_on_rounded, size: 40, color: Colors.red),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.locationAddress ?? (isMr ? 'शेताचे लोकेशन' : 'Farm Location'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(isMr ? 'Google Maps वर पहा' : 'View on Google Maps', style: const TextStyle(fontSize: 11, color: Color(0xFF008069))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // Contact Card
              if (message.type == ChatMessageType.contact) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: Color(0xFF008069),
                        child: Icon(Icons.person, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.contactName ?? (isMr ? 'शेतकरी संपर्क' : 'Farmer Contact'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              message.contactPhone ?? '+91 9765797782',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () {},
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF008069), size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Message',
                                style: TextStyle(
                                  color: Color(0xFF008069),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () async {
                          final cName = message.contactName ?? (isMr ? 'शेतकरी संपर्क' : 'Farmer Contact');
                          final cPhone = message.contactPhone ?? '';
                          final cCompany = isMr ? 'बजबळकर रोपवाटिका' : 'Bajbalkar Nursery';
                          final success = await PhoneContactService.openContactEditor(
                            name: cName,
                            phone: cPhone,
                            company: cCompany,
                          );
                          if (!success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isMr
                                      ? 'संपर्क तपशील: $cName ($cPhone)'
                                      : 'Contact details: $cName ($cPhone)',
                                ),
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.person_add_rounded, color: Color(0xFF008069), size: 14),
                              const SizedBox(width: 4),
                              Text(
                                isMr ? 'सेव्ह करा' : 'Save',
                                style: const TextStyle(
                                  color: Color(0xFF008069),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],

              // ── Prescription Message Card ──
              if (message.type == ChatMessageType.prescription) ...[
                _buildPrescriptionCard(context, isMr),
                const SizedBox(height: 6),
              ],

              // Text message (hide raw text for prescription since card is rendered)
              if (message.type != ChatMessageType.prescription && message.text != null && message.text!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2.0, bottom: 2.0),
                  child: Text(
                    message.text!,
                    style: const TextStyle(fontSize: 15, color: Color(0xFF111827), height: 1.3),
                  ),
                ),

              // ── 3. Footer: Star, Edited, Time, Delivery Status ──
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (message.isStarred)
                    const Padding(
                      padding: EdgeInsets.only(right: 4.0),
                      child: Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                    ),
                  if (message.isEdited)
                    Padding(
                      padding: const EdgeInsets.only(right: 4.0),
                      child: Text(isMr ? 'संपादित' : 'edited', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ),
                  Text(
                    timeStr,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    _buildDeliveryTick(message.deliveryStatus),
                  ],
                  // 🏷️ Kept message badge or ⏱ Expiry countdown badge
                  if (message.isKept) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.bookmark_rounded, size: 12, color: Color(0xFF008069)),
                  ] else if (message.expiresAt != null) ...[
                    const SizedBox(width: 6),
                    Builder(builder: (_) {
                      final remaining = message.expiresAt!.difference(DateTime.now());
                      final String expiryText;
                      if (remaining.isNegative) {
                        expiryText = '⏱ 0s';
                      } else if (remaining.inDays > 0) {
                        expiryText = '⏱ ${remaining.inDays}d';
                      } else if (remaining.inHours > 0) {
                        expiryText = '⏱ ${remaining.inHours}h';
                      } else {
                        expiryText = '⏱ ${remaining.inMinutes}m';
                      }
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          expiryText,
                          style: const TextStyle(fontSize: 10, color: Color(0xFFE65100), fontWeight: FontWeight.w600),
                        ),
                      );
                    }),
                  ],
                ],
              ),

              // ── 4. Emoji Reactions Pill ──
              if (message.reactions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (_) => MessageReactionsSheet(message: message, isMe: isMe),
                      );
                    },
                    child: Wrap(
                      spacing: 4,
                      children: message.reactions
                          .map((r) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.06),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  r,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ], // end else (not deleted)
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeliveryTick(String status) {
    switch (status.toLowerCase()) {
      case 'read':
        return const Icon(Icons.done_all_rounded, size: 16, color: Color(0xFF34B7F1));
      case 'delivered':
        return const Icon(Icons.done_all_rounded, size: 16, color: Color(0xFF94A3B8));
      case 'sent':
        return const Icon(Icons.done_rounded, size: 16, color: Color(0xFF94A3B8));
      default:
        return const Icon(Icons.access_time_rounded, size: 13, color: Color(0xFF94A3B8));
    }
  }

  Widget _buildPrescriptionCard(BuildContext context, bool isMr) {
    Map<String, dynamic> data = {};
    try {
      if (message.text != null && message.text!.trim().startsWith('{')) {
        data = jsonDecode(message.text!);
      }
    } catch (_) {}

    final crop = data['crop']?.toString() ?? (isMr ? 'पीक: डाळिंब' : 'Crop: Pomegranate');
    final diagnosis = data['diagnosis']?.toString() ??
        (isMr ? 'जिवाणूजन्य तेलकट डाग (बॅक्टेरियल ब्लाइट)' : 'Bacterial Blight Diagnosis');
    final chemical = data['chemicalTreatment']?.toString() ??
        (isMr
            ? 'कॉपर ऑक्सिक्लोराईड (COC 50% WP) २.५ ग्रॅम + स्ट्रेप्टोसायक्लिन ०.५ ग्रॅम प्रति लिटर'
            : 'Copper Oxychloride (50% WP) 2.5g + Streptocycline 0.5g / L');
    final bio = data['bioAlternative']?.toString() ??
        (isMr ? 'स्यूडोमोनास फ्लुरोसेन्स ५ मिली प्रति लिटर' : 'Pseudomonas fluorescens 5ml / L');
    final advice = data['applicationAdvice']?.toString() ??
        (isMr ? 'सकाळी ९ च्या आत किंवा संध्याकाळी ऊन कमी झाल्यावर फवारावे.' : 'Spray early morning or late afternoon.');
    final doctor = data['prescribedBy']?.toString() ?? (isMr ? 'डॉ. बजबळकर (वरिष्ठ कृषी तज्ज्ञ)' : 'Dr. Bajbalkar (Agronomist)');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF008069), Color(0xFF047857)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isMr ? 'तज्ज्ञ कृषी सल्ला व औषधोपचार' : 'Verified Agronomist Prescription',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('RX', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Crop & Diagnosis
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        crop,
                        style: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  diagnosis,
                  style: const TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const Divider(height: 16, thickness: 0.8),

                // Chemical Treatment
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.medication_liquid_rounded, size: 16, color: Color(0xFF0284C7)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMr ? 'रासायनिक औषध व प्रमाण:' : 'Chemical Treatment & Dosage:',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            chemical,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Bio Alternative
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.eco_rounded, size: 16, color: Color(0xFF16A34A)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMr ? 'सेंद्रिय / जैविक पर्याय:' : 'Organic / Bio Alternative:',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bio,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Application Advice
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFFD97706)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          advice,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Prescribed By
                Text(
                  '👨‍🌾 $doctor',
                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 8),

                // Action Buttons (Agricultural Actions, No E-commerce)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.bookmark_add_outlined, size: 14, color: Color(0xFF008069)),
                        label: Text(
                          isMr ? 'सल्ला सेव्ह करा' : 'Save Advice',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF008069)),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          try {
                            context.read<ChatNotifier>().toggleStarMessage(message.id);
                          } catch (_) {}
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF008069),
                              content: Text(
                                isMr
                                    ? '⭐ $crop चा सल्ला शेती दैनंदिनीत जतन केला!'
                                    : '⭐ Prescription for $crop saved to farm diary!',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.question_answer_outlined, size: 14, color: Colors.white),
                        label: Text(
                          isMr ? 'अधिक विचारा' : 'Ask Follow-up',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF008069),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (onReplyTap != null) {
                            onReplyTap!();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isMr
                                      ? '$crop सल्ल्याबद्दल संदेश टाईप करा...'
                                      : 'Type your question about $crop advice...',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
