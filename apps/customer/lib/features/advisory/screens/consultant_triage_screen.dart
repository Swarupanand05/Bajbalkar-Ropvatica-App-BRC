import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../calling/screens/call_screen.dart';
import '../../calling/state/call_notifier.dart';
import '../models/advisory_models.dart';
import '../state/advisory_notifier.dart';

class ConsultantTriageScreen extends StatefulWidget {
  const ConsultantTriageScreen({super.key});

  @override
  State<ConsultantTriageScreen> createState() => _ConsultantTriageScreenState();
}

class _ConsultantTriageScreenState extends State<ConsultantTriageScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<AdvisoryNotifier>().fetchConsultantQueue();
    });
  }

  @override
  Widget build(BuildContext context) {
    final advisory = context.watch<AdvisoryNotifier>();
    final tickets = advisory.consultantTickets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmer Advisory Triage Desk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => advisory.fetchConsultantQueue(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => advisory.fetchConsultantQueue(),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            // Quick Status Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('${tickets.length}', 'Open Tickets', Icons.pending_actions_rounded),
                  Container(height: 36, width: 1, color: Colors.white24),
                  _buildStatItem('0', 'Prescribed Today', Icons.check_circle_outline_rounded),
                  Container(height: 36, width: 1, color: Colors.white24),
                  _buildStatItem('100%', 'Response Rate', Icons.trending_up_rounded),
                ],
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Pending Crop Diagnoses (Action Required)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            if (tickets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 56, color: Color(0xFF10B981)),
                      SizedBox(height: 12),
                      Text(
                        'सर्व प्रकरणे हाताळली आहेत / All tickets cleared',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF334155)),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'No pending farmer consultations in triage queue.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...tickets.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildTriageCard(context, t),
                  )),
          ],
        ),
      ),
    );
  }

  static Widget _buildStatItem(String count, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(count, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildTriageCard(BuildContext context, AdvisoryTicket t) {
    final imageUrl = t.attachments.isNotEmpty
        ? t.attachments.first
        : 'https://images.unsplash.com/photo-1592417817098-8f3d6ef2c815?auto=format&fit=crop&w=400&q=80';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        t.customerId ?? 'ROP-00001',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(t.farmerName ?? 'Farmer', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                Text(
                  '${DateTime.now().difference(t.createdAt).inMinutes} mins ago',
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imageUrl,
                    width: 70,
                    height: 70,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 70,
                      height: 70,
                      color: Colors.grey[300],
                      child: const Icon(Icons.eco_rounded, color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.cropName, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary, fontSize: 12.5)),
                      const SizedBox(height: 2),
                      Text(t.description, style: const TextStyle(fontSize: 12, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      if (t.suggestedDiagnosis != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'AI: ${t.suggestedDiagnosis}',
                            style: TextStyle(color: Colors.amber[900], fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.call_rounded, size: 14),
                    label: const Text('Call Farmer', style: TextStyle(fontSize: 11.5)),
                    onPressed: () {
                      context.read<CallNotifier>().initiateCall(
                            receiverId: t.customerId ?? 'ROP-00001',
                            isVideo: false,
                          );
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CallScreen(isVideo: false)),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.medication_rounded, size: 14),
                    label: const Text('Issue Rx', style: TextStyle(fontSize: 11.5)),
                    onPressed: () => _showPrescriptionBottomSheet(context, t),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

  void _showPrescriptionBottomSheet(BuildContext context, AdvisoryTicket ticket) {
    final diagCtrl = TextEditingController(text: ticket.suggestedDiagnosis ?? 'Fungal Blight / Karpa');
    final chemCtrl = TextEditingController(text: 'Amistar Top (Azoxystrobin + Difenoconazole)');
    final doseCtrl = TextEditingController(text: '1 ml per Litre of water');
    final bioCtrl = TextEditingController(text: 'Bio-Shakti Pseudomonas fluorescens (5 g/L)');
    final timeCtrl = TextEditingController(text: 'Morning 06:30 AM – 09:30 AM');
    final precCtrl = TextEditingController(text: 'Mix with non-ionic sticker; spray after morning dew dries.');
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 16, right: 16, top: 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Issue Mobile Prescription: ${ticket.cropName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: diagCtrl,
                    decoration: const InputDecoration(labelText: 'Diagnosed Problem', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: chemCtrl,
                    decoration: const InputDecoration(labelText: 'Chemical Formulation', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: doseCtrl,
                    decoration: const InputDecoration(labelText: 'Dosage & Water Ratio', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bioCtrl,
                    decoration: const InputDecoration(labelText: 'Bio / Organic Alternative', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: timeCtrl,
                    decoration: const InputDecoration(labelText: 'Application Timing', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: precCtrl,
                    decoration: const InputDecoration(labelText: 'Precautions & Mixing Notes', border: OutlineInputBorder(), isDense: true),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: isSubmitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.send_rounded),
                      label: Text(isSubmitting ? 'Sending Prescription...' : 'Send Prescription & Dosage Card to Farmer'),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              setSheetState(() => isSubmitting = true);
                              final ok = await context.read<AdvisoryNotifier>().prescribeDiagnosis(
                                    ticketId: ticket.id,
                                    diagnosis: diagCtrl.text.trim(),
                                    chemicalTreatment: chemCtrl.text.trim(),
                                    bioAlternative: bioCtrl.text.trim(),
                                    dosage: doseCtrl.text.trim(),
                                    applicationTiming: timeCtrl.text.trim(),
                                    precautions: precCtrl.text.trim(),
                                  );
                              if (context.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(ok
                                        ? 'Prescription successfully sent to ${ticket.farmerName ?? "farmer"}!'
                                        : 'Prescription recorded locally (offline sync enabled)!'),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
