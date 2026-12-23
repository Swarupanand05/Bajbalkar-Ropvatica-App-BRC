import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/consultant_colors.dart';
import '../state/triage_notifier.dart';
import '../models/ticket_models.dart';
import 'prescription_builder_screen.dart';

class TicketDetailScreen extends StatelessWidget {
  final AdvisoryTicket ticket;
  const TicketDetailScreen({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(ticket.status);
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(ticket.createdAt);

    return Scaffold(
      backgroundColor: ConsultantColors.backgroundLight,
      appBar: AppBar(
        title: Text(ticket.ticketNumber, style: const TextStyle(fontSize: 14, fontFamily: 'monospace')),
        backgroundColor: ConsultantColors.primary,
        actions: [
          if (!ticket.isResolved && !ticket.isClosed)
            TextButton.icon(
              icon: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 16),
              label: const Text('Prescribe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PrescriptionBuilderScreen(ticket: ticket)),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Status Banner ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(_statusIcon(ticket.status), color: statusColor, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Status: ${ticket.status}',
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 15)),
                      if (ticket.assignedConsultantName != null)
                        Text('Assigned to: ${ticket.assignedConsultantName}',
                            style: const TextStyle(fontSize: 12, color: ConsultantColors.textSecondary)),
                    ],
                  ),
                ),
                Text(dateStr, style: const TextStyle(fontSize: 10, color: ConsultantColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Farmer Info ────────────────────────────────────────────
          _SectionCard(
            title: 'Farmer Details',
            icon: Icons.person_rounded,
            children: [
              _InfoRow('Name', ticket.farmerName),
              _InfoRow('Phone', ticket.farmerPhone),
              _InfoRow('Location', '${ticket.village}, ${ticket.district}'),
            ],
          ),
          const SizedBox(height: 12),

          // ── Crop Issue ─────────────────────────────────────────────
          _SectionCard(
            title: 'Crop Issue',
            icon: Icons.eco_rounded,
            children: [
              _InfoRow('Crop', ticket.cropName),
              _InfoRow('Title', ticket.title),
              const SizedBox(height: 8),
              Text('Description', style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(ticket.description, style: const TextStyle(fontSize: 13.5, height: 1.5)),
            ],
          ),

          // ── Crop Photo ─────────────────────────────────────────────
          if (ticket.imageUrl != null && ticket.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                ticket.imageUrl!,
                fit: BoxFit.cover,
                height: 200,
                errorBuilder: (_, __, ___) => Container(
                  height: 140,
                  color: Colors.grey.shade200,
                  child: const Center(child: Icon(Icons.image_rounded, size: 48, color: Colors.grey)),
                ),
              ),
            ),
          ],

          // ── Prescription (if exists) ───────────────────────────────
          if (ticket.prescription != null) ...[
            const SizedBox(height: 16),
            _PrescriptionCard(prescription: ticket.prescription!),
          ],

          const SizedBox(height: 24),

          // ── Action Buttons ─────────────────────────────────────────
          if (ticket.isOpen) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.assignment_ind_rounded),
                label: const Text('Assign to Me', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ConsultantColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final ok = await context.read<TriageNotifier>().assignToSelf(ticket.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(ok ? '✓ Case assigned to you' : 'Assignment failed'),
                      backgroundColor: ok ? ConsultantColors.emerald : Colors.red,
                    ));
                    if (ok) Navigator.pop(context);
                  }
                },
              ),
            ),
          ],

          if (!ticket.isResolved && !ticket.isClosed) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.medical_services_rounded, color: ConsultantColors.primary),
                label: const Text('Write Prescription',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: ConsultantColors.primary)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: ConsultantColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PrescriptionBuilderScreen(ticket: ticket)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Color _statusColor(String status) => switch (status) {
        'Open'       => ConsultantColors.statusOpen,
        'Assigned'   => ConsultantColors.statusAssigned,
        'InProgress' => ConsultantColors.statusInProgress,
        'Resolved'   => ConsultantColors.statusResolved,
        _            => ConsultantColors.statusClosed,
      };

  IconData _statusIcon(String status) => switch (status) {
        'Open'       => Icons.inbox_rounded,
        'Assigned'   => Icons.person_search_rounded,
        'InProgress' => Icons.pending_actions_rounded,
        'Resolved'   => Icons.check_circle_rounded,
        _            => Icons.archive_rounded,
      };
}

// ── Prescription Card ──────────────────────────────────────────────
class _PrescriptionCard extends StatelessWidget {
  final Prescription prescription;
  const _PrescriptionCard({required this.prescription});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ConsultantColors.statusResolved.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ConsultantColors.statusResolved.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                const Icon(Icons.medical_services_rounded, color: ConsultantColors.statusResolved, size: 20),
                const SizedBox(width: 8),
                const Text('Prescription Issued', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ConsultantColors.statusOpen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(prescription.severity,
                      style: const TextStyle(color: ConsultantColors.statusOpen, fontWeight: FontWeight.bold, fontSize: 11)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow('Diagnosis', prescription.diagnosedIssue),
                if (prescription.chemicalTreatment.isNotEmpty)
                  _InfoRow('Chemical Rx', prescription.chemicalTreatment),
                if (prescription.bioTreatment.isNotEmpty)
                  _InfoRow('Bio Rx', prescription.bioTreatment),
                _InfoRow('Dosage', prescription.dosageInstructions),
                _InfoRow('Method', prescription.applicationMethod),
                _InfoRow('Follow-up', 'After ${prescription.followUpDays} days'),
                if (prescription.notes.isNotEmpty)
                  _InfoRow('Notes', prescription.notes),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ─────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: ConsultantColors.primary),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: ConsultantColors.primary)),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(14), child: Column(children: children)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 12, color: ConsultantColors.textMuted, fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
