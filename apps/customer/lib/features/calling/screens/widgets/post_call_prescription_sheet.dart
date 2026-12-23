import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/state/auth_notifier.dart';
import '../../../chat/models/message_model.dart';
import '../../../chat/state/chat_notifier.dart';

class PostCallPrescriptionSheet extends StatefulWidget {
  final String callDurationText;
  final String? conversationId;
  final String? consultantName;

  const PostCallPrescriptionSheet({
    super.key,
    required this.callDurationText,
    this.conversationId,
    this.consultantName,
  });

  @override
  State<PostCallPrescriptionSheet> createState() => _PostCallPrescriptionSheetState();
}

class _PostCallPrescriptionSheetState extends State<PostCallPrescriptionSheet> {
  final TextEditingController _cropController = TextEditingController(text: 'डाळिंब');
  final TextEditingController _diagnosisController = TextEditingController(text: 'जिवाणूजन्य तेलकट डाग - तेल्या रोग');
  final TextEditingController _chemicalController = TextEditingController(
    text: 'कॉपर ऑक्सिक्लोराईड (COC 50% WP) २.५ ग्रॅम + स्ट्रेप्टोसायक्लिन ०.५ ग्रॅम प्रति लिटर पाणी',
  );
  final TextEditingController _bioController = TextEditingController(
    text: 'स्यूडोमोनास फ्लुरोसेन्स ५ मिली प्रति लिटर किंवा ट्रायकोडर्मा ५ ग्रॅम प्रति लिटर',
  );
  final TextEditingController _adviceController = TextEditingController(
    text: 'सकाळी ९ वाजेपूर्वी किंवा ऊन कमी झाल्यावर संध्याकाळी फवारणी करावी. स्टिकर अवश्य वापरावे.',
  );

  bool _isPublishing = false;

  @override
  void dispose() {
    _cropController.dispose();
    _diagnosisController.dispose();
    _chemicalController.dispose();
    _bioController.dispose();
    _adviceController.dispose();
    super.dispose();
  }

  Future<void> _publishToChat() async {
    setState(() => _isPublishing = true);
    final chat = context.read<ChatNotifier>();
    final convId = widget.conversationId ?? chat.activeConversationId ?? 'consultant_bajbalkar_1';
    final doctor = widget.consultantName ?? 'बजबळकर रोपवाटिका कृषी सल्लागार';

    final data = {
      'crop': _cropController.text.trim(),
      'diagnosis': _diagnosisController.text.trim(),
      'chemicalTreatment': _chemicalController.text.trim(),
      'bioAlternative': _bioController.text.trim(),
      'applicationAdvice': _adviceController.text.trim(),
      'prescribedBy': doctor,
      'callDuration': widget.callDurationText,
    };

    await chat.sendMediaMessage(
      conversationId: convId,
      type: ChatMessageType.prescription,
      text: jsonEncode(data),
    );

    if (mounted) {
      setState(() => _isPublishing = false);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isMr = true;
    try {
      final auth = Provider.of<AuthNotifier?>(context, listen: false);
      if (auth != null) isMr = auth.currentLanguage == 'mr';
    } catch (_) {
      isMr = true;
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header Banner
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.verified_user_rounded, color: Color(0xFF008069), size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMr ? 'कॉल नंतरचा कृषी सल्ला अहवाल' : 'Post-Call Agronomist Prescription',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isMr ? 'कॉल कालावधी' : 'Call Duration'}: ${widget.callDurationText} • ${widget.consultantName ?? (isMr ? 'सल्लागार' : 'Consultant')}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Crop Name
            Text(
              isMr ? 'पिकाचे नाव:' : 'Crop Name:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _cropController,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 14),

            // Diagnosis
            Text(
              isMr ? 'कीड / रोग निदान:' : 'Pest / Disease Diagnosis:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _diagnosisController,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
            const SizedBox(height: 14),

            // Chemical Treatment & Dosage
            Text(
              isMr ? 'रासायनिक औषधोपचार व फवारणी प्रमाण:' : 'Chemical Treatment & Dosage:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _chemicalController,
              maxLines: 2,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
            const SizedBox(height: 14),

            // Bio Alternative
            Text(
              isMr ? 'सेंद्रिय / जैविक पर्याय:' : 'Organic / Bio Alternative:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _bioController,
              maxLines: 2,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
            const SizedBox(height: 14),

            // Application Advice
            Text(
              isMr ? 'फवारणीची काळजी व वेळ:' : 'Application Advice & Precautions:',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _adviceController,
              maxLines: 2,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: const BorderSide(color: Color(0xFF94A3B8)),
                    ),
                    child: Text(
                      isMr ? 'वगळा' : 'Skip',
                      style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isPublishing ? null : _publishToChat,
                    icon: _isPublishing
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    label: Text(
                      isMr ? 'चॅटमध्ये पाठवा' : 'Publish to Chat',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008069),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
