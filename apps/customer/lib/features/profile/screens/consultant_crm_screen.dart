import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/state/auth_notifier.dart';
import '../../calling/screens/call_screen.dart';
import '../../calling/state/call_notifier.dart';
import '../../chat/models/message_model.dart';
import '../../chat/screens/chat_conversation_screen.dart';
import '../state/farmer_notifier.dart';

class ConsultantCrmScreen extends StatefulWidget {
  const ConsultantCrmScreen({super.key});

  @override
  State<ConsultantCrmScreen> createState() => _ConsultantCrmScreenState();
}

class _ConsultantCrmScreenState extends State<ConsultantCrmScreen> {
  String _searchQuery = '';
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<FarmerNotifier>().searchFarmers();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() => _searchQuery = val);
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted && val.trim().isNotEmpty) {
        context.read<FarmerNotifier>().searchFarmers(crop: val.trim(), village: val.trim());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final farmerNotifier = context.watch<FarmerNotifier>();

    // Live results only
    final List<Map<String, dynamic>> displayed = [];

    for (final f in farmerNotifier.searchResults) {
      displayed.add({
        'id': f.customerId,
        'name': f.name,
        'nameMr': f.nameMr,
        'phone': f.phoneNumber.isNotEmpty ? f.phoneNumber : '',
        'location': '${f.village}, ${f.taluka}',
        'locationMr': '${f.village}, ${f.taluka}',
        'holdings': '${f.totalLandAcres} Acres',
        'holdingsMr': '${f.totalLandAcres} एकर',
        'crops': f.crops.map((c) => c.name).join(', '),
        'cropsMr': f.crops.map((c) => c.name).join(', '),
        'status': 'Registered Farmer',
      });
    }

    final filtered = displayed.where((f) {
      final q = _searchQuery.toLowerCase();
      return f['id'].toString().toLowerCase().contains(q) ||
          f['name'].toString().toLowerCase().contains(q) ||
          (f['nameMr'] ?? '').toString().toLowerCase().contains(q) ||
          f['location'].toString().toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(isMr ? 'शेतकरी नोंदणी यादी' : 'Farmer Directory'),
      ),
      body: Column(
        children: [
          // Search Box
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: isMr ? 'ROP-ID, नाव किंवा गावावरून शोधा...' : 'Search by ROP-ID, Name, or Village...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: AppColors.backgroundLight,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),

          // Total Count Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isMr ? 'एकूण शेतकरी: ${filtered.length}' : 'Total Farmers: ${filtered.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondaryLight),
                ),
                if (farmerNotifier.isSearching)
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
              ],
            ),
          ),

          // Farmer List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      isMr ? 'कोणतेही निकाल आढळले नाहीत' : 'No farmers found matching query',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final f = filtered[index];
                      return _buildFarmerCard(context, f, isMr);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFarmerCard(BuildContext context, Map<String, dynamic> f, bool isMr) {
    final name = isMr ? (f['nameMr'] ?? f['name']) : f['name'];
    final location = isMr ? (f['locationMr'] ?? f['location']) : f['location'];
    final holdings = isMr ? (f['holdingsMr'] ?? f['holdings']) : f['holdings'];
    final crops = isMr ? (f['cropsMr'] ?? f['crops']) : f['crops'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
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
                        f['id'],
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    f['status'] ?? 'Active',
                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 10.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(location, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(width: 12),
                const Icon(Icons.landscape_rounded, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(holdings, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.eco_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(crops, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.call_rounded, size: 14),
                    label: Text(isMr ? 'कॉल करा' : 'Call Farmer', style: const TextStyle(fontSize: 11.5)),
                    onPressed: () {
                      context.read<CallNotifier>().initiateCall(
                            receiverId: f['id'],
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
                    icon: const Icon(Icons.chat_rounded, size: 14),
                    label: Text(isMr ? 'मेसेज पाठवा' : 'Chat', style: const TextStyle(fontSize: 11.5)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatConversationScreen(
                            conversation: ConversationSummary(
                              id: f['id'],
                              type: 'Direct',
                              title: name,
                              lastMessageText: 'Consultation conversation',
                              lastMessageTime: DateTime.now(),
                              unreadCount: 0,
                            ),
                          ),
                        ),
                      );
                    },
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
}
