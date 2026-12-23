import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/services/biometric_auth_service.dart';
import '../models/message_model.dart';
import '../state/chat_notifier.dart';

class ViewOnceMediaScreen extends StatefulWidget {
  final ChatMessage message;

  const ViewOnceMediaScreen({super.key, required this.message});

  @override
  State<ViewOnceMediaScreen> createState() => _ViewOnceMediaScreenState();
}

class _ViewOnceMediaScreenState extends State<ViewOnceMediaScreen> {
  final BiometricAuthService _bioService = BiometricAuthService.instance;
  bool _previousSecurityState = false;

  @override
  void initState() {
    super.initState();
    _enableScreenProtection();
  }

  Future<void> _enableScreenProtection() async {
    _previousSecurityState = await _bioService.isScreenSecurityEnabled();
    // Hardware-level screenshot prevention
    await _bioService.applyWindowScreenSecurity(true);
  }

  @override
  void dispose() {
    // Restore user's previous preference
    _bioService.applyWindowScreenSecurity(_previousSecurityState);
    super.dispose();
  }

  void _closeAndMarkOpened() {
    context.read<ChatNotifier>().markViewOnceOpened(widget.message.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final hasLocal = msg.mediaFileName != null && File(msg.mediaFileName!).existsSync();
    final remoteUrl = (msg.mediaStorageKey != null && msg.mediaStorageKey!.isNotEmpty)
        ? (msg.mediaStorageKey!.startsWith('http')
            ? msg.mediaStorageKey!
            : ApiEndpoints.mediaFile(msg.mediaStorageKey!))
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _closeAndMarkOpened();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
            onPressed: _closeAndMarkOpened,
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF008069).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF25D366), width: 1.2),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.looks_one_rounded, size: 16, color: Color(0xFF25D366)),
                    SizedBox(width: 4),
                    Text(
                      'View Once',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF25D366)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: Stack(
          children: [
            // Media Content
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 3.5,
                child: hasLocal
                    ? Image.file(
                        File(msg.mediaFileName!),
                        fit: BoxFit.contain,
                      )
                    : (remoteUrl != null
                        ? CachedNetworkImage(
                            imageUrl: remoteUrl,
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(color: Color(0xFF008069)),
                            ),
                            errorWidget: (_, __, ___) => const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.broken_image_rounded, color: Colors.grey, size: 64),
                                SizedBox(height: 12),
                                Text(
                                  'Media expired or unavailable',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          )
                        : const Center(
                            child: Icon(Icons.image_not_supported_rounded, color: Colors.grey, size: 64),
                          )),
              ),
            ),

            // Bottom Zero-Leak Security Banner
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_rounded, color: Color(0xFF25D366), size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hardware screenshot blocking active • Disappears after closing',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
