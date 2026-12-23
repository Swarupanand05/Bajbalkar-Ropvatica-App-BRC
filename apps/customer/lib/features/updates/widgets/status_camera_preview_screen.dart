import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/status_models.dart';
import 'status_privacy_selector_sheet.dart';
import 'status_action_chips_picker.dart';

class StatusCameraPreviewScreen extends StatefulWidget {
  final File imageFile;
  final Function(String caption, StatusPrivacy privacy, List<String> privacyExcludeIds, List<String> privacyIncludeIds, List<StatusActionChip> actionChips)? onSendStatus;

  const StatusCameraPreviewScreen({
    super.key,
    required this.imageFile,
    this.onSendStatus,
  });

  @override
  State<StatusCameraPreviewScreen> createState() => _StatusCameraPreviewScreenState();
}

class _StatusCameraPreviewScreenState extends State<StatusCameraPreviewScreen> {
  final TextEditingController _captionController = TextEditingController();
  bool _isSending = false;
  StatusPrivacy _privacy = StatusPrivacy.myContacts;
  List<String> _privacyExcludeIds = [];
  List<String> _privacyIncludeIds = [];
  List<StatusActionChip> _actionChips = [];

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  void _submitStatus() async {
    setState(() => _isSending = true);
    final caption = _captionController.text.trim();
    if (widget.onSendStatus != null) {
      widget.onSendStatus!(caption, _privacy, _privacyExcludeIds, _privacyIncludeIds, _actionChips);
    }
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isMr ? 'स्टेटस यशस्वीरित्या पाठवले!' : 'Status updated successfully!'),
        backgroundColor: const Color(0xFF008069),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _openPrivacySelector(bool isMr) async {
    final result = await StatusPrivacySelectorSheet.show(
      context,
      initialPrivacy: _privacy,
      initialContactIds: _privacy == StatusPrivacy.myContactsExcept ? _privacyExcludeIds : _privacyIncludeIds,
      isMr: isMr,
    );
    if (result != null) {
      setState(() {
        _privacy = result.privacy;
        if (result.privacy == StatusPrivacy.myContactsExcept) {
          _privacyExcludeIds = result.contactIds;
          _privacyIncludeIds = [];
        } else if (result.privacy == StatusPrivacy.onlyShareWith) {
          _privacyIncludeIds = result.contactIds;
          _privacyExcludeIds = [];
        } else {
          _privacyExcludeIds = [];
          _privacyIncludeIds = [];
        }
      });
    }
  }

  Future<void> _openChipsPicker(bool isMr) async {
    final result = await StatusActionChipsPicker.show(
      context,
      initialChips: _actionChips,
      isMr: isMr,
    );
    if (result != null) setState(() => _actionChips = result);
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Fullscreen Image Preview
          Positioned.fill(
            child: Image.file(
              widget.imageFile,
              fit: BoxFit.contain,
            ),
          ),

          // Top Action Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    // Privacy Selector pill
                    GestureDetector(
                      onTap: () => _openPrivacySelector(isMr),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_outline, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              _privacy.label(isMr: isMr),
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.crop_rotate_rounded, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.title_rounded, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 26),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Caption & Sending Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              color: Colors.black.withOpacity(0.6),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Recipient Pills + Action Chip badge
                    Wrap(
                      spacing: 8,
                      children: [
                        GestureDetector(
                          onTap: () => _openPrivacySelector(isMr),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2C34),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.motion_photos_on_outlined, color: Color(0xFF25D366), size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '${isMr ? "स्टेटस •" : "Status •"} ${_privacy.label(isMr: isMr)}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 14),
                              ],
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _openChipsPicker(isMr),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _actionChips.isNotEmpty ? const Color(0xFF1B4D2E) : const Color(0xFF1F2C34),
                              borderRadius: BorderRadius.circular(16),
                              border: _actionChips.isNotEmpty ? Border.all(color: const Color(0xFF4CAF50), width: 1) : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🎯', style: TextStyle(fontSize: 13)),
                                const SizedBox(width: 4),
                                Text(
                                  _actionChips.isEmpty
                                      ? (isMr ? 'क्रिया' : 'Actions')
                                      : '${_actionChips.length} ${isMr ? "क्रिया" : "action${_actionChips.length > 1 ? "s" : ""}"}'  ,
                                  style: TextStyle(
                                    color: _actionChips.isNotEmpty ? const Color(0xFF4CAF50) : Colors.white70,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Caption Input & Send FAB
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2C34),
                              borderRadius: BorderRadius.circular(26),
                            ),
                            child: TextField(
                              controller: _captionController,
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                              maxLines: 4,
                              minLines: 1,
                              decoration: InputDecoration(
                                hintText: isMr ? 'कॅप्शन जोडा...' : 'Add a caption...',
                                hintStyle: const TextStyle(color: Colors.white60),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                prefixIcon: const Icon(Icons.add_photo_alternate_rounded, color: Colors.white70),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FloatingActionButton(
                          heroTag: 'send_status_btn',
                          backgroundColor: const Color(0xFF00A884),
                          foregroundColor: Colors.white,
                          elevation: 2,
                          mini: true,
                          onPressed: _isSending ? null : _submitStatus,
                          child: _isSending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.send_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
