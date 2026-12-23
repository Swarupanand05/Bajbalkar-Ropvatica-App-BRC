import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_endpoints.dart';

// ── Model ──────────────────────────────────────────────────────────
class _CaseStats {
  final int open, assigned, inProgress, resolved, closed;
  const _CaseStats({
    this.open = 0, this.assigned = 0, this.inProgress = 0,
    this.resolved = 0, this.closed = 0,
  });
  int get total => open + assigned + inProgress + resolved + closed;
  int get resolutionRate => total > 0 ? ((resolved + closed) / total * 100).round() : 0;
}

class _FarmerStats {
  final int farmers, consultants, total;
  const _FarmerStats({this.farmers = 0, this.consultants = 0, this.total = 0});
}

// ── Admin Status Screen ────────────────────────────────────────────
class AdminStatusScreen extends StatefulWidget {
  const AdminStatusScreen({super.key});

  @override
  State<AdminStatusScreen> createState() => _AdminStatusScreenState();
}

class _AdminStatusScreenState extends State<AdminStatusScreen> {
  _CaseStats _cases = const _CaseStats();
  _FarmerStats _farmers = const _FarmerStats();
  bool _loading = true;
  DateTime _lastRefresh = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _refresh());
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final caseRes = await api.get(ApiEndpoints.adminCaseStatusSummary);
      final farmRes = await api.get(ApiEndpoints.adminFarmerCount);

      if (caseRes.statusCode == 200 && caseRes.data is Map) {
        final d = caseRes.data;
        setState(() {
          _cases = _CaseStats(
            open: d['open'] ?? 0,
            assigned: d['assigned'] ?? 0,
            inProgress: d['inProgress'] ?? 0,
            resolved: d['resolved'] ?? 0,
            closed: d['closed'] ?? 0,
          );
        });
      }
      if (farmRes.statusCode == 200 && farmRes.data is Map) {
        final d = farmRes.data;
        setState(() {
          _farmers = _FarmerStats(
            farmers: d['farmers'] ?? 0,
            consultants: d['consultants'] ?? 0,
            total: d['totalUsers'] ?? 0,
          );
        });
      }
    } catch (_) {
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _lastRefresh = DateTime.now();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Case Status Dashboard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('Admin View · 50K–70K Scale', style: TextStyle(fontSize: 10, color: Colors.white60)),
          ],
        ),
        backgroundColor: const Color(0xFF1E3A5F),
        actions: [
          IconButton(
            icon: _loading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loading ? null : _refresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Last refresh
            Text(
              'Last updated: ${_lastRefresh.hour}:${_lastRefresh.minute.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 12),

            // Scale capacity banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A5F), Color(0xFF0F5A2B)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_rounded, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('System Scale Capacity', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text('${_farmers.farmers.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} Farmers Registered',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        const Text('Target: 50,000 – 70,000 Farmers', style: TextStyle(color: Colors.white60, fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text('${_cases.resolutionRate}%\nResolved',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Case Status Grid
            const Text('Case Status Overview', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _StatusCard('Open / Pending', _cases.open, Icons.error_outline_rounded, Colors.red, _cases.total),
                _StatusCard('Assigned', _cases.assigned, Icons.person_search_rounded, Colors.orange, _cases.total),
                _StatusCard('In Progress', _cases.inProgress, Icons.pending_actions_rounded, Colors.blue, _cases.total),
                _StatusCard('Resolved', _cases.resolved, Icons.check_circle_rounded, Colors.green, _cases.total),
              ],
            ),
            const SizedBox(height: 12),
            _StatusCard('Closed', _cases.closed, Icons.archive_rounded, Colors.grey, _cases.total, fullWidth: true),
            const SizedBox(height: 20),

            // Funnel
            const Text('Advisory Case Funnel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _FunnelBar('Open', _cases.open, _cases.total, Colors.red),
            _FunnelBar('Assigned', _cases.assigned, _cases.total, Colors.orange),
            _FunnelBar('In Progress', _cases.inProgress, _cases.total, Colors.blue),
            _FunnelBar('Resolved', _cases.resolved, _cases.total, Colors.green),
            _FunnelBar('Closed', _cases.closed, _cases.total, Colors.grey),
            const SizedBox(height: 20),

            // Team KPIs
            const Text('Team Statistics', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _KpiTile('Active Consultants', '${_farmers.consultants}', Icons.support_agent_rounded, Colors.teal)),
                const SizedBox(width: 12),
                Expanded(child: _KpiTile('Total Cases', '${_cases.total}', Icons.assignment_rounded, Colors.purple)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Widgets ────────────────────────────────────────────────────────
class _StatusCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final int total;
  final bool fullWidth;

  const _StatusCard(this.label, this.value, this.icon, this.color, this.total, {this.fullWidth = false});

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (value / total * 100).round() : 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: fullWidth
          ? Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    Text('$value cases ($pct%)',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, color: color, size: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text('$pct%', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$value', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                    Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ],
            ),
    );
  }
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
              Text('$value (${(pct * 100).round()}%)', style: const TextStyle(fontSize: 12, color: Colors.grey)),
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

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _KpiTile(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
              Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
