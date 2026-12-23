import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/chat_backup_service.dart';
import '../../auth/state/auth_notifier.dart';

class ChatTransferScreen extends StatefulWidget {
  final bool isReceivingMode;

  const ChatTransferScreen({super.key, this.isReceivingMode = false});

  @override
  State<ChatTransferScreen> createState() => _ChatTransferScreenState();
}

class _ChatTransferScreenState extends State<ChatTransferScreen> {
  bool _isTransferring = false;
  bool _isCompleted = false;
  double _progress = 0.0;
  String _statusText = '';

  void _startTransferProcess(bool isMr) async {
    final service = await ChatBackupService.create();
    setState(() {
      _isTransferring = true;
      _progress = 0.0;
      _statusText = isMr ? 'वाय-फाय आणि पीअर-टू-पीअर कनेक्शन तपासत आहे...' : 'Scanning for nearby phone on Wi-Fi...';
    });

    service.transferChats().listen((data) {
      if (!mounted) return;
      setState(() {
        _progress = data.progress;
        _statusText = data.status;
        if (data.progress >= 1.0) {
          _isTransferring = false;
          _isCompleted = true;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          isMr ? 'चॅट ट्रान्सफर करा' : 'Transfer chats',
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              // Animated Phone Graphic
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.phonelink_setup_rounded,
                  size: 54,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 24),

              Text(
                widget.isReceivingMode
                    ? (isMr ? 'नवीन फोनवर चॅट स्वीकारा' : 'Receive chats on new phone')
                    : (isMr ? 'दुसऱ्या फोनवर चॅट पाठवा' : 'Transfer chats to new phone'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              Text(
                isMr
                    ? 'गुगल ड्राइव्हशिवाय तुमचे सर्व संदेश, फोटो आणि कृषी नोंदी थेट दुसऱ्या फोनवर वाय-फाय द्वारे सुरक्षित पाठवा.'
                    : 'Transfer your complete chat history, crop consultations, and media privately without using Google Drive.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondaryLight, height: 1.5),
              ),

              const SizedBox(height: 32),

              // Step-by-Step Instructions Card
              if (!_isTransferring && !_isCompleted) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F8FA),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    children: [
                      _buildStepRow(
                        step: '1',
                        title: isMr ? 'दोन्ही फोन एकाच वाय-फाय वर ठेवा' : 'Keep both phones on the same Wi-Fi',
                        subtitle: isMr ? 'किंवा एका फोनचा हॉटस्पॉट चालू करा' : 'Or turn on hotspot on one device',
                      ),
                      const Divider(height: 24),
                      _buildStepRow(
                        step: '2',
                        title: isMr ? 'नवीन फोनवर QR कोड स्कॅन करा' : 'Scan QR code on your new phone',
                        subtitle: isMr ? 'स्थानिक सुरक्षित कनेक्शन स्थापित होईल' : 'Establishes encrypted local P2P transfer',
                      ),
                      const Divider(height: 24),
                      _buildStepRow(
                        step: '3',
                        title: isMr ? 'स्क्रीन चालू ठेवा' : 'Keep both phones unlocked',
                        subtitle: isMr ? 'डेटा ट्रान्सफर पूर्ण होईपर्यंत थांबा' : 'Wait until data sync completes',
                      ),
                    ],
                  ),
                ),
              ],

              // Progress Section
              if (_isTransferring || _isCompleted) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _isCompleted ? const Color(0xFFE8F5E9) : const Color(0xFFF1F8E9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _isCompleted ? Icons.check_circle_rounded : Icons.wifi_protected_setup_rounded,
                        color: _isCompleted ? const Color(0xFF2E7D32) : AppColors.primary,
                        size: 44,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _isCompleted
                            ? (isMr ? 'चॅट ट्रान्सफर यशस्वीरित्या पूर्ण!' : 'Chat transfer completed!')
                            : _statusText,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _isCompleted ? const Color(0xFF2E7D32) : Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 8,
                          backgroundColor: Colors.black12,
                          color: _isCompleted ? const Color(0xFF2E7D32) : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(_progress * 100).toInt()}%',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              // Start / Finish Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isTransferring
                      ? null
                      : (_isCompleted ? () => Navigator.pop(context) : () => _startTransferProcess(isMr)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isTransferring
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isCompleted
                              ? (isMr ? 'पूर्ण झाले' : 'Done')
                              : (isMr ? 'ट्रान्सफर सुरू करा' : 'Start Transfer'),
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepRow({required String step, required String title, required String subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: AppColors.primary,
          child: Text(step, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight)),
            ],
          ),
        ),
      ],
    );
  }
}
