import 'package:flutter/material.dart';
import '../../../../core/services/chat_media_service.dart';

class VoiceRecordBar extends StatefulWidget {
  final Function(String path, int durationSeconds) onSendAudio;
  final VoidCallback onCancel;

  const VoiceRecordBar({
    super.key,
    required this.onSendAudio,
    required this.onCancel,
  });

  @override
  State<VoiceRecordBar> createState() => _VoiceRecordBarState();
}

class _VoiceRecordBarState extends State<VoiceRecordBar> with SingleTickerProviderStateMixin {
  final ChatMediaService _mediaService = ChatMediaService();
  int _recordSeconds = 0;
  bool _isRecording = true;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _initAndStartRecording();
  }

  Future<void> _initAndStartRecording() async {
    await _mediaService.startAudioRecording();
    _startTimer();
  }

  @override
  void dispose() {
    _animController.dispose();
    _isRecording = false;
    super.dispose();
  }

  void _startTimer() async {
    while (_isRecording && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted && _isRecording) {
        setState(() => _recordSeconds++);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_recordSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_recordSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, -1),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Pulsating red dot
            FadeTransition(
              opacity: _animController,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$mins:$secs',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent),
            ),
            const SizedBox(width: 14),
            // Dynamic waveform simulation
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  14,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 3,
                    height: ((i * 7 + _recordSeconds * 5) % 24 + 6).toDouble(),
                    decoration: BoxDecoration(
                      color: const Color(0xFF008069),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
            // Cancel / Delete Trash icon
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey, size: 24),
              tooltip: 'Cancel recording',
              onPressed: () async {
                _isRecording = false;
                await _mediaService.stopAudioRecording();
                widget.onCancel();
              },
            ),
            const SizedBox(width: 4),
            // Send Voice Note button
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFF008069),
              child: IconButton(
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                onPressed: () async {
                  _isRecording = false;
                  final path = await _mediaService.stopAudioRecording();
                  widget.onSendAudio(path ?? '', _recordSeconds);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
