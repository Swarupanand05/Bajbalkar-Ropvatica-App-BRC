import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/chat_database_helper.dart';
import '../../../core/services/chat_backup_service.dart';
import '../state/auth_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import 'profile_setup_screen.dart';
import '../../chat/screens/chat_transfer_screen.dart';

class RestoreBackupScreen extends StatefulWidget {
  final String phoneNumber;

  const RestoreBackupScreen({super.key, required this.phoneNumber});

  @override
  State<RestoreBackupScreen> createState() => _RestoreBackupScreenState();
}

class _RestoreBackupScreenState extends State<RestoreBackupScreen> {
  ChatBackupService? _backupService;
  BackupInfo? _backupInfo;
  bool _isLoadingInfo = true;
  bool _isRestoring = false;
  bool _isFinished = false;
  double _progress = 0.0;
  String _statusMessage = '';
  int _restoredCount = 0;

  @override
  void initState() {
    super.initState();
    _loadBackupInfo();
  }

  Future<void> _loadBackupInfo() async {
    final service = await ChatBackupService.create();
    if (!service.hasExistingBackup()) {
      if (mounted) {
        _goToProfileSetup(isSkipped: true);
      }
      return;
    }
    final info = service.getBackupInfo();
    if (mounted) {
      setState(() {
        _backupService = service;
        _backupInfo = info;
        _isLoadingInfo = false;
      });
    }
  }

  void _startRestore(bool isMr) {
    if (_backupService == null || _isRestoring) return;

    setState(() {
      _isRestoring = true;
      _progress = 0.0;
      _statusMessage = isMr ? 'गुगल ड्राइव्हशी संपर्क साधत आहे...' : 'Connecting to Google Drive...';
    });

    _backupService!.restoreBackup().listen(
      (data) {
        if (!mounted) return;
        setState(() {
          _progress = data.progress;
          _statusMessage = data.status;
          _restoredCount = data.restoredCount;
          if (data.progress >= 1.0) {
            _isRestoring = false;
            _isFinished = true;
          }
        });
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _isRestoring = false;
          _statusMessage = isMr ? 'बॅकअप पुनर्संचयित करण्यात अडचण आली' : 'Error restoring backup';
        });
      },
    );
  }

  void _showSkipConfirmationDialog(bool isMr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isMr ? 'बॅकअप पुनर्संचयित करणे वगळायचे?' : 'Skip restoring?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          isMr
              ? 'जर तुम्ही आता पुनर्संचयित करणे वगळले, तर तुम्ही नंतर तुमचे संदेश आणि कृषी सल्ला इतिहास परत मिळवू शकणार नाही.'
              : "You will not be able to restore your chat history and advisory consultations later if you skip restoring now.",
          style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              isMr ? 'रद्द करा' : 'Cancel',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // close dialog
              _goToProfileSetup(isSkipped: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              isMr ? 'वगळा' : 'Skip',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _goToProfileSetup({bool isSkipped = false}) async {
    if (isSkipped) {
      // User explicitly requested to skip restore:
      // Purge prior local chats from SQLite and clear in-memory conversations
      // so the new user gets a completely clean, fresh experience.
      try {
        await ChatDatabaseHelper.instance.clearAllData();
        if (mounted) {
          context.read<ChatNotifier>().clearConversations();
        }
      } catch (e) {
        debugPrint('[RestoreBackup] Notice clearing previous chats: $e');
      }
    }
    await _backupService?.markRestoredOrSkipped();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ProfileSetupScreen(phoneNumber: widget.phoneNumber),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    if (_isLoadingInfo) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final info = _backupInfo;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          isMr ? 'बॅकअप पुनर्संचयित करा' : 'Restore backup',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_download_rounded,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title and Description
              Center(
                child: Text(
                  isMr ? 'गुगल ड्राइव्ह बॅकअप सापडला' : 'Backup found',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  isMr
                      ? 'तुमचे जुने संदेश, कृषी सल्ला आणि फोटो परत मिळवण्यासाठी बॅकअप पुनर्संचयित करा.'
                      : 'Restore your chat history, advisory tickets, and photos from Google Drive.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondaryLight, height: 1.4),
                ),
              ),
              const SizedBox(height: 24),

              // Backup Metadata Card (WhatsApp Style)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_circle_outlined, color: AppColors.primary, size: 24),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMr ? 'गुगल खाते' : 'Google Account',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryLight),
                              ),
                              Text(
                                info?.googleAccount ?? 'bajbalkar.farmer@gmail.com',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 18, color: Colors.black54),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(isMr ? 'बॅकअप वेळ' : 'Backup Date', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                Text(
                                  info?.lastBackupTime != null
                                      ? '${info!.lastBackupTime!.day}/${info.lastBackupTime!.month}/${info.lastBackupTime!.year}'
                                      : (isMr ? 'काल, १०:३० AM' : 'Yesterday, 10:30 AM'),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.storage_rounded, size: 18, color: Colors.black54),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(isMr ? 'आकार' : 'Size', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                Text(
                                  info?.backupSize ?? '2.4 MB',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Restoring Progress Section
              if (_isRestoring || _isFinished) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _isFinished ? const Color(0xFFE8F5E9) : const Color(0xFFF1F8E9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isFinished ? Icons.check_circle_rounded : Icons.sync_rounded,
                            color: _isFinished ? const Color(0xFF2E7D32) : AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isFinished
                                  ? (isMr
                                      ? 'पूर्ण झाले! $_restoredCount संदेश पुनर्संचयित झाले.'
                                      : 'Complete! $_restoredCount messages restored.')
                                  : _statusMessage,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _isFinished ? const Color(0xFF2E7D32) : Colors.black87,
                              ),
                            ),
                          ),
                          Text(
                            '${(_progress * 100).toInt()}%',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _progress,
                          backgroundColor: Colors.black12,
                          color: _isFinished ? const Color(0xFF2E7D32) : AppColors.primary,
                          minHeight: 6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              // Chat Transfer Alternative Link
              if (!_isRestoring && !_isFinished)
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChatTransferScreen(isReceivingMode: true),
                        ),
                      );
                    },
                    icon: const Icon(Icons.phonelink_ring_rounded, size: 18, color: AppColors.primary),
                    label: Text(
                      isMr
                          ? 'गुगल ड्राइव्हशिवाय जुन्या फोनवरून थेट ट्रान्सफर करा'
                          : 'Transfer directly from old phone without Google Drive',
                      style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              // Action Buttons
              if (!_isFinished) ...[
                Row(
                  children: [
                    // SKIP BUTTON
                    Expanded(
                      flex: 1,
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _isRestoring ? null : () => _showSkipConfirmationDialog(isMr),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.black26),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            isMr ? 'वगळा' : 'Skip',
                            style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // RESTORE BUTTON
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isRestoring ? null : () => _startRestore(isMr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 1,
                          ),
                          child: _isRestoring
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.history_rounded, color: Colors.white, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      isMr ? 'पुनर्संचयित करा' : 'Restore',
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                // FINISHED NEXT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _goToProfileSetup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      isMr ? 'पुढे जा' : 'Next',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
