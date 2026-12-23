import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/consultant_colors.dart';
import '../state/triage_notifier.dart';
import '../models/ticket_models.dart';
import 'ticket_detail_screen.dart';

const _statusColors = {
  'Open':       ConsultantColors.statusOpen,
  'Assigned':   ConsultantColors.statusAssigned,
  'InProgress': ConsultantColors.statusInProgress,
  'Resolved':   ConsultantColors.statusResolved,
  'Closed':     ConsultantColors.statusClosed,
};

const _statusLabels = {
  'Open': 'Open', 'Assigned': 'Assigned',
  'InProgress': 'In Progress', 'Resolved': 'Resolved', 'Closed': 'Closed',
};

class TriageDeskScreen extends StatefulWidget {
  const TriageDeskScreen({super.key});

  @override
  State<TriageDeskScreen> createState() => _TriageDeskScreenState();
}

class _TriageDeskScreenState extends State<TriageDeskScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<TriageNotifier>().fetchSharedInbox();
    });
  }

  @override
  Widget build(BuildContext context) {
    final triage = context.watch<TriageNotifier>();

    return Scaffold(
      backgroundColor: ConsultantColors.backgroundLight,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Triage Desk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            Text('Shared Inbox · Crop Advisory Cases', style: TextStyle(fontSize: 10, color: Colors.white60)),
          ],
        ),
        backgroundColor: ConsultantColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => triage.fetchSharedInbox(),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Summary KPI Row ───────────────────────────────────
          Container(
            color: ConsultantColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                _KpiChip('Open', triage.openCount, ConsultantColors.statusOpen),
                const SizedBox(width: 8),
                _KpiChip('Assigned', triage.assignedCount, ConsultantColors.statusAssigned),
                const SizedBox(width: 8),
                _KpiChip('In Progress', triage.inProgressCount, ConsultantColors.statusInProgress),
                const SizedBox(width: 8),
                _KpiChip('Done', triage.resolvedCount, ConsultantColors.statusResolved),
              ],
            ),
          ),

          // ── Filter Chips ─────────────────────────────────────
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: TriageFilter.values.map((f) {
                final selected = triage.filter == f;
                final label = f.name[0].toUpperCase() + f.name.substring(1);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(label, style: TextStyle(
                      fontSize: 12,
                      color: selected ? Colors.white : ConsultantColors.textPrimary,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    )),
                    selected: selected,
                    selectedColor: ConsultantColors.primary,
                    backgroundColor: Colors.white,
                    checkmarkColor: Colors.white,
                    side: BorderSide(color: selected ? ConsultantColors.primary : ConsultantColors.border),
                    onSelected: (_) => triage.setFilter(f),
                  ),
                );
              }).toList(),
            ),
          ),

          // ── Ticket List ──────────────────────────────────────
          Expanded(
            child: triage.isLoading
                ? const Center(child: CircularProgressIndicator(color: ConsultantColors.primary))
                : triage.tickets.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.assignment_late_outlined, size: 64, color: Colors.grey),
                            SizedBox(height: 12),
                            Text('No tickets in this category', style: TextStyle(color: ConsultantColors.textSecondary)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => triage.fetchSharedInbox(),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: triage.tickets.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) => _TicketCard(ticket: triage.tickets[idx]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ── KPI Summary Chip ──────────────────────────────────────────────
class _KpiChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _KpiChip(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text('$count', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
              Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}

// ── Ticket Card ───────────────────────────────────────────────────
class _TicketCard extends StatelessWidget {
  final AdvisoryTicket ticket;
  const _TicketCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final color = _statusColors[ticket.status] ?? Colors.grey;
    final statusLabel = _statusLabels[ticket.status] ?? ticket.status;
    final timeAgo = _timeAgo(ticket.createdAt);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: ticket)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(left: BorderSide(color: color, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ticket.ticketNumber,
                      style: const TextStyle(fontSize: 11, color: ConsultantColors.textMuted, fontFamily: 'monospace')),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(statusLabel,
                        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(ticket.title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person_rounded, size: 13, color: ConsultantColors.textMuted),
                  const SizedBox(width: 4),
                  Text(ticket.farmerName, style: const TextStyle(fontSize: 12, color: ConsultantColors.textSecondary)),
                  const SizedBox(width: 12),
                  const Icon(Icons.eco_rounded, size: 13, color: ConsultantColors.textMuted),
                  const SizedBox(width: 4),
                  Text(ticket.cropName, style: const TextStyle(fontSize: 12, color: ConsultantColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, size: 13, color: ConsultantColors.textMuted),
                  const SizedBox(width: 4),
                  Text('${ticket.village}, ${ticket.district}',
                      style: const TextStyle(fontSize: 11, color: ConsultantColors.textMuted)),
                  const Spacer(),
                  Text(timeAgo, style: const TextStyle(fontSize: 11, color: ConsultantColors.textMuted)),
                ],
              ),
              if (ticket.isOpen) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.assignment_ind_rounded, size: 16),
                    label: const Text('Take This Case', style: TextStyle(fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ConsultantColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () async {
                      final ok = await context.read<TriageNotifier>().assignToSelf(ticket.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok ? 'Ticket assigned to you ✓' : 'Failed to assign ticket'),
                          backgroundColor: ok ? ConsultantColors.emerald : Colors.red,
                        ));
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return DateFormat('dd MMM').format(dt);
  }
}
