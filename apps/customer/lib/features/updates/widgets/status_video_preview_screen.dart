import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/status_models.dart';
import 'status_privacy_selector_sheet.dart';
import 'status_action_chips_picker.dart';

class StatusVideoPreviewScreen extends StatefulWidget {
  final File videoFile;
  final Function(
    String caption,
    bool isMuted,
    StatusPrivacy privacy,
    List<String> privacyExcludeIds,
    List<String> privacyIncludeIds,
    List<StatusActionChip> actionChips,
  )? onSendStatus;

  const StatusVideoPreviewScreen({
    super.key,
    required this.videoFile,
    this.onSendStatus,
  });

  @override
  State<StatusVideoPreviewScreen> createState() => _StatusVideoPreviewScreenState();
}

class _StatusVideoPreviewScreenState extends State<StatusVideoPreviewScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _captionController = TextEditingController();
  bool _isSending = false;
  bool _isPlaying = true;
  bool _isMuted = false;
  double _playbackProgress = 0.0;
  late AnimationController _animController;
  StatusPrivacy _privacy = StatusPrivacy.myContacts;
  List<String> _privacyExcludeIds = [];
  List<String> _privacyIncludeIds = [];
  List<StatusActionChip> _actionChips = [];

  @override
  void initState() {
    super.initState();
    // Simulate 15-second status video playback loop
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..addListener(() {
        if (mounted) {
          setState(() {
            _playbackProgress = _animController.value;
          });
        }
      })..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _animController.repeat();
        }
      });

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      if (_isPlaying) {
        _animController.stop();
        _isPlaying = false;
      } else {
        _animController.forward();
        _isPlaying = true;
      }
    });
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
  }

  void _submitStatus() async {
    setState(() => _isSending = true);
    final caption = _captionController.text.trim();
    if (widget.onSendStatus != null) {
      widget.onSendStatus!(caption, _isMuted, _privacy, _privacyExcludeIds, _privacyIncludeIds, _actionChips);
    }
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.videocam_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(isMr ? 'व्हिडिओ स्टेटस यशस्वीरित्या पाठवले!' : 'Video status updated successfully!'),
            ),
          ],
        ),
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
    if (result != null) {
      setState(() => _actionChips = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final fileName = widget.videoFile.path.split(Platform.pathSeparator).last;
    final fileSizeMb = (widget.videoFile.lengthSync() / (1024 * 1024)).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Video Playback Area
          GestureDetector(
            onTap: _togglePlayPause,
            child: Container(
              color: Colors.black,
              width: double.infinity,
              height: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Video Representation Card
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: const Color(0xFF111B21),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: const Color(0xFF00A884).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF00A884), width: 2),
                          ),
                          child: const Icon(
                            Icons.videocam_rounded,
                            color: Color(0xFF00A884),
                            size: 64,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Video • $fileSizeMb MB • Max 30s',
                            style: const TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Play / Pause Overlay Icon
                  if (!_isPlaying)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 54),
                    ),
                ],
              ),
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
                    const SizedBox(width: 4),
                    // WhatsApp Audio Mute Toggle
                    IconButton(
                      icon: Icon(
                        _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                        color: _isMuted ? Colors.redAccent : Colors.white,
                        size: 26,
                      ),
                      tooltip: _isMuted ? 'Muted' : 'Sound on',
                      onPressed: _toggleMute,
                    ),
                    // Video 30s badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.timer_outlined, color: Color(0xFF25D366), size: 14),
                          SizedBox(width: 4),
                          Text('0:30', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.content_cut_rounded, color: Colors.white, size: 24),
                      tooltip: 'Trim',
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.white, size: 24),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: const Icon(Icons.title_rounded, color: Colors.white, size: 24),
                      onPressed: () {},
                    ),
                    // Action Chips Button
                    GestureDetector(
                      onTap: () => _openChipsPicker(isMr),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: _actionChips.isNotEmpty ? const Color(0xFF00A884).withOpacity(0.3) : Colors.white12,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _actionChips.isNotEmpty ? const Color(0xFF00A884) : Colors.white30,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🎯', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 4),
                            Text(
                              _actionChips.isEmpty
                                  ? (isMr ? 'शेती क्रिया' : 'Farm Actions')
                                  : '${_actionChips.length}',
                              style: TextStyle(
                                color: _actionChips.isNotEmpty ? const Color(0xFF00A884) : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 24),
                      onPressed: () {},
                    ),
                  ],

                  ),
                ),
              ),
            ),

          // Video Scrubber / Timeline bar (WhatsApp 30s bar)
          Positioned(
            top: 100,
            left: 16,
            right: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _playbackProgress,
                backgroundColor: Colors.white24,
                color: const Color(0xFF00A884),
                minHeight: 4,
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
              color: Colors.black.withValues(alpha: 0.65),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Recipient Pills (Status • Privacy Selector)
                    GestureDetector(
                      onTap: () => _openPrivacySelector(isMr),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2C34),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.motion_photos_on_outlined, color: Color(0xFF25D366), size: 16),
                            const SizedBox(width: 6),
                            Text(
                              '${isMr ? "स्टेटस" : "Status"} • ${_privacy.label(isMr: isMr)}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.keyboard_arrow_down, color: Colors.white54, size: 16),
                          ],
                        ),
                      ),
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
                                hintText: isMr ? 'व्हिडिओसाठी कॅप्शन जोडा...' : 'Add a caption for video...',
                                hintStyle: const TextStyle(color: Colors.white60),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                prefixIcon: const Icon(Icons.videocam_outlined, color: Colors.white70),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FloatingActionButton(
                          heroTag: 'send_video_status_btn',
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
