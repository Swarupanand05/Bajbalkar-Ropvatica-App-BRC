import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../models/advisory_models.dart';
import '../state/advisory_notifier.dart';

class SharedInboxScreen extends StatefulWidget {
  const SharedInboxScreen({super.key});

  @override
  State<SharedInboxScreen> createState() => _SharedInboxScreenState();
}

class _SharedInboxScreenState extends State<SharedInboxScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _tabs = [
    'All',
    'Unassigned',
    'My Queue',
    'Urgent',
    'SLA Breached',
    'Resolved',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    Future.microtask(() {
      if (mounted) context.read<AdvisoryNotifier>().fetchSharedInbox();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<SharedInboxItemModel> _filterTickets(List<SharedInboxItemModel> all, String tab) {
    switch (tab) {
      case 'Unassigned':
        return all.where((t) => !t.isClaimed && t.status != 'Resolved').toList();
      case 'My Queue':
        return all.where((t) => t.claimedByMemberId != null && t.status != 'Resolved').toList();
      case 'Urgent':
        return all.where((t) => t.severity.toLowerCase() == 'critical' && t.status != 'Resolved').toList();
      case 'SLA Breached':
        return all.where((t) => t.isSlaBreached).toList();
      case 'Resolved':
        return all.where((t) => t.status == 'Resolved').toList();
      default:
        return all;
    }
  }

  @override
  Widget build(BuildContext context) {
    final advisory = context.watch<AdvisoryNotifier>();
    final allTickets = advisory.sharedInboxItems;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shared Operations Triage Desk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => advisory.fetchSharedInbox(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          tabs: _tabs.map((t) {
            final count = _filterTickets(allTickets, t).length;
            return Tab(text: '$t ($count)');
          }).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs.map((tab) => _buildTicketList(_filterTickets(allTickets, tab))).toList(),
      ),
    );
  }

  Widget _buildTicketList(List<SharedInboxItemModel> tickets) {
    if (tickets.isEmpty) {
      return const Center(
        child: Text('No tickets in this category', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: tickets.length,
      itemBuilder: (context, index) {
        final t = tickets[index];
        final isCritical = t.severity.toLowerCase() == 'critical';
        final isClaimed = t.isClaimed;
        final isViewing = t.isViewing;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: isCritical ? Colors.redAccent.withValues(alpha: 0.5) : Colors.transparent),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(t.farmerCustomerId, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                        const SizedBox(width: 8),
                        Text(t.farmerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    Text(t.ticketNumber, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 8),

                Text(t.cropName, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary, fontSize: 13)),
                const SizedBox(height: 2),
                Text(t.title, style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                const SizedBox(height: 10),

                // Soft Collision Banner if another staff is active
                if (isViewing)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.visibility_rounded, size: 14, color: Colors.amber[900]),
                        const SizedBox(width: 6),
                        Text(
                          '🟢 ${t.activeViewingMemberNames.join(", ")} is viewing this case',
                          style: TextStyle(color: Colors.amber[900], fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),

                // Action Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (isClaimed)
                      Text(
                        '👤 Claimed by: ${t.claimedByMemberName ?? "Staff"}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
                      )
                    else
                      const Text(
                        '🟡 Unassigned Pool',
                        style: TextStyle(fontSize: 11, color: Colors.orange, fontWeight: FontWeight.bold),
                      ),

                    Row(
                      children: [
                        if (!isClaimed)
                          ElevatedButton(
                            onPressed: () async {
                              final ok = await context.read<AdvisoryNotifier>().claimSharedTicket(
                                    t.ticketId,
                                    t.ticketVersion,
                                    memberName: 'Kalidas Bajbalkar',
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(ok ? 'Claimed ticket ${t.ticketNumber}!' : 'Optimistic lock updated ticket!')),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              textStyle: const TextStyle(fontSize: 11.5),
                            ),
                            child: const Text('Claim Ticket'),
                          ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            context.read<AdvisoryNotifier>().setSharedViewing(
                                  t.ticketId,
                                  true,
                                  memberName: 'Kalidas Bajbalkar',
                                );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Opened desk for ${t.ticketNumber}')),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            textStyle: const TextStyle(fontSize: 11.5),
                          ),
                          child: const Text('Open Desk'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
