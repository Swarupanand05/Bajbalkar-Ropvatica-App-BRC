import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/consultant_colors.dart';
import '../auth/state/auth_notifier.dart';
import '../triage/state/triage_notifier.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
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
    final auth   = context.watch<AuthNotifier>();

    final total    = triage.openCount + triage.assignedCount + triage.inProgressCount + triage.resolvedCount;
    final resolved = triage.resolvedCount;
    final resRate  = total > 0 ? (resolved / total * 100).round() : 0;

    return Scaffold(
      backgroundColor: ConsultantColors.backgroundLight,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dashboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            Text('Case Analytics · 50K–70K Farmer Network', style: TextStyle(fontSize: 10, color: Colors.white60)),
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
      body: RefreshIndicator(
        onRefresh: () => triage.fetchSharedInbox(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Greeting ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [ConsultantColors.primary, ConsultantColors.primaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.support_agent_rounded, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Welcome back, Agronomist', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const Text('Dr. Consultant', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(auth.userRole,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text('$resRate%', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                      const Text('Resolved', style: TextStyle(color: Colors.white70, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── KPI Grid ────────────────────────────────────────
            const Text('Case Status Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                _StatTile('Open Cases', triage.openCount, Icons.inbox_rounded, ConsultantColors.statusOpen),
                _StatTile('Assigned', triage.assignedCount, Icons.person_search_rounded, ConsultantColors.statusAssigned),
                _StatTile('In Progress', triage.inProgressCount, Icons.pending_actions_rounded, ConsultantColors.statusInProgress),
                _StatTile('Resolved / Closed', triage.resolvedCount, Icons.check_circle_rounded, ConsultantColors.statusResolved),
              ],
            ),
            const SizedBox(height: 20),

            // ── Funnel Bars ─────────────────────────────────────
            const Text('Advisory Funnel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _FunnelBar('Open', triage.openCount, total, ConsultantColors.statusOpen),
            _FunnelBar('Assigned', triage.assignedCount, total, ConsultantColors.statusAssigned),
            _FunnelBar('In Progress', triage.inProgressCount, total, ConsultantColors.statusInProgress),
            _FunnelBar('Resolved', triage.resolvedCount, total, ConsultantColors.statusResolved),
            const SizedBox(height: 20),

            // ── Quick Access to Triage ──────────────────────────
            if (triage.openCount > 0) ...[
              const Text('Pending Action', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ConsultantColors.statusOpen.withValues(alpha: 0.06),
                  border: Border.all(color: ConsultantColors.statusOpen.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: ConsultantColors.statusOpen, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${triage.openCount} cases awaiting triage',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const Text('Farmers are waiting for expert advice',
                              style: TextStyle(fontSize: 12, color: ConsultantColors.textSecondary)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ConsultantColors.statusOpen,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        // Switch to triage tab
                      },
                      child: const Text('Go to Desk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  const _StatTile(this.label, this.count, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border(left: BorderSide(color: color, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$count', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
                Text(label, style: const TextStyle(fontSize: 11, color: ConsultantColors.textSecondary)),
              ],
            ),
          ],
        ),
      );
}

class _FunnelBar extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  const _FunnelBar(this.label, this.value, this.total, this.color);

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? value / total : 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('$value (${(pct * 100).round()}%)', style: const TextStyle(fontSize: 12, color: ConsultantColors.textMuted)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
