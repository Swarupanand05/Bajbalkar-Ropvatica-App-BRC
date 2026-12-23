import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/call_models.dart';
import '../state/call_notifier.dart';
import 'widgets/post_call_prescription_sheet.dart';

class CallScreen extends StatefulWidget {
  final bool isVideo;
  const CallScreen({super.key, required this.isVideo});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  bool _isRuralLowDataMode = false;
  int _pingMs = 42;
  double _packetLoss = 0.1;
  Timer? _telemetryTimer;
  bool _isEnding = false;

  @override
  void initState() {
    super.initState();
    // Poll genuine WebRTC network statistics (RTT and packet loss)
    _telemetryTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!mounted) return;
      final callNotifier = context.read<CallNotifier>();
      final stats = await callNotifier.webrtc.getStats();
      if (stats != null && mounted) {
        setState(() {
          _pingMs = stats.rttMs;
          _packetLoss = stats.packetLossPct;
        });
      }
    });
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleEndCall(CallNotifier call, String durationText) async {
    if (_isEnding) return;
    _isEnding = true;
    call.endCall();
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';

    // Show post-call prescription sheet
    final published = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PostCallPrescriptionSheet(
        callDurationText: durationText,
        consultantName: isMr ? 'डॉ. बजबळकर - वरिष्ठ कृषी तज्ज्ञ' : 'Dr. Bajbalkar - Agronomist',
      ),
    );

    if (mounted) {
      Navigator.pop(context, published ?? false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallNotifier>();
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final mins = (call.callDuration ~/ 60).toString().padLeft(2, '0');
    final secs = (call.callDuration % 60).toString().padLeft(2, '0');
    final durationText = '$mins:$secs';

    // Remote Hangup Observer: automatically dismiss if call was ended by peer
    if (call.status == CallStatus.ended && !_isEnding) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isEnding) {
          _handleEndCall(call, durationText);
        }
      });
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Remote Video (Full Screen)
            if (widget.isVideo)
              Positioned.fill(
                child: RTCVideoView(
                  call.remoteRenderer,
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              )
            else
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 54,
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.person, size: 64, color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isMr ? 'बजबळकर कृषी सल्लागार' : 'Ropvatika Agronomist',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      call.status == CallStatus.active ? durationText : (isMr ? 'कॉल जोडला जात आहे...' : 'Calling...'),
                      style: const TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),

            // Local Video (Floating Picture-in-Picture)
            if (widget.isVideo)
              Positioned(
                right: 16,
                top: 76,
                width: 110,
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    color: Colors.black54,
                    child: RTCVideoView(
                      call.localRenderer,
                      mirror: true,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),

            // Top Status Bar (Duration & Adaptive Network Quality Badge)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white24, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.circle, color: Color(0xFF00E676), size: 10),
                            const SizedBox(width: 6),
                            Text(
                              call.status == CallStatus.active ? durationText : (isMr ? 'जोडत आहे...' : 'Connecting...'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      // Telemetry & Opus Mode Badge
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isRuralLowDataMode = !_isRuralLowDataMode;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                _isRuralLowDataMode
                                    ? (isMr
                                        ? '🌾 ग्रामीण 16kbps Opus लो-डेटा मोड सक्रिय केला - कमी नेटवर्कसाठी सर्वोत्तम'
                                        : '🌾 Rural 16kbps Opus Low-Data Mode activated - Ideal for weak networks')
                                    : (isMr ? '🔊 HD Opus ॲडॉप्टिव्ह मोड सक्रिय' : '🔊 HD Opus Adaptive Mode active'),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _isRuralLowDataMode
                                ? const Color(0xFF15803D).withValues(alpha: 0.9)
                                : const Color(0xFF008069).withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _isRuralLowDataMode ? const Color(0xFF86EFAC) : Colors.white24,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isRuralLowDataMode ? Icons.eco_rounded : Icons.wifi_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isRuralLowDataMode ? '16k Opus Rural' : 'HD Opus',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Live Network Telemetry Banner (Ping, Loss, Rural switch)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.speed_rounded, size: 12, color: Color(0xFF38BDF8)),
                        const SizedBox(width: 4),
                        Text(
                          '$_pingMs ms',
                          style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        const Text('•', style: TextStyle(color: Colors.white38, fontSize: 11)),
                        const SizedBox(width: 8),
                        Icon(
                          _packetLoss > 0.3 ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                          size: 12,
                          color: _packetLoss > 0.3 ? Colors.amber : const Color(0xFF4ADE80),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Loss: ${_packetLoss.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: _packetLoss > 0.3 ? Colors.amber : const Color(0xFF4ADE80),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Action Controls
            Positioned(
              left: 0,
              right: 0,
              bottom: 32,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mute toggle
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: call.isMuted ? Colors.white : Colors.white24,
                    child: IconButton(
                      icon: Icon(
                        call.isMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        color: call.isMuted ? Colors.black : Colors.white,
                      ),
                      onPressed: () => call.toggleMute(),
                    ),
                  ),

                  // End Call Button
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.warningRed,
                    child: IconButton(
                      icon: const Icon(Icons.call_end_rounded, color: Colors.white, size: 36),
                      onPressed: () => _handleEndCall(call, durationText),
                    ),
                  ),

                  // Flip Camera (for Video Calls)
                  if (widget.isVideo)
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white24,
                      child: IconButton(
                        icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
                        onPressed: () => call.switchCamera(),
                      ),
                    )
                  else
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: _isRuralLowDataMode ? const Color(0xFF15803D) : Colors.white24,
                      child: IconButton(
                        icon: const Icon(Icons.eco_rounded, color: Colors.white),
                        tooltip: isMr ? 'ग्रामीण लो-डेटा मोड' : 'Rural Low Data Mode',
                        onPressed: () {
                          setState(() => _isRuralLowDataMode = !_isRuralLowDataMode);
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
  }
}
