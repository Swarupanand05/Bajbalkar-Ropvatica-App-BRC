import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../auth/state/auth_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import '../models/call_models.dart';
import '../state/call_notifier.dart';
import 'call_screen.dart';
import 'create_call_link_screen.dart';
import 'new_group_call_screen.dart';

class NewCallScreen extends StatefulWidget {
  const NewCallScreen({super.key});

  @override
  State<NewCallScreen> createState() => _NewCallScreenState();
}

class _NewCallScreenState extends State<NewCallScreen> {
  List<dynamic> _contacts = [];
  List<dynamic> _filteredContacts = [];
  bool _isLoading = false;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchContacts();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredContacts = List.from(_contacts);
      } else {
        _filteredContacts = _contacts.where((c) {
          final name = (c['name']?.toString() ?? c['displayName']?.toString() ?? '').toLowerCase();
          final phone = (c['phoneNumber']?.toString() ?? c['phone']?.toString() ?? '').toLowerCase();
          return name.contains(query) || phone.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _fetchContacts() async {
    setState(() => _isLoading = true);
    final chatNotifier = context.read<ChatNotifier>();
    List<dynamic> fetched = [];
    try {
      final res = await chatNotifier.apiClient.get(ApiEndpoints.userContacts);
      if (res.statusCode == 200) {
        if (res.data is List) {
          fetched = res.data;
        } else if (res.data is Map && res.data['items'] is List) {
          fetched = res.data['items'];
        }
      }
    } catch (_) {}

    final currentUserId = chatNotifier.currentUserId;
    _contacts = fetched.where((u) => u['id']?.toString() != currentUserId).toList();
    _filteredContacts = List.from(_contacts);
    if (mounted) setState(() => _isLoading = false);
  }

  void _startCall({required dynamic contact, required CallType type}) async {
    final id = contact['id']?.toString() ?? 'unknown';
    final isVideo = type == CallType.video;

    try {
      await context.read<CallNotifier>().initiateCall(
        receiverId: id,
        isVideo: isVideo,
      );
    } catch (_) {}

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CallScreen(isVideo: isVideo),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMr ? 'संपर्क निवडा' : 'Select contact',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              isMr ? '${_filteredContacts.length} संपर्क' : '${_filteredContacts.length} contacts',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Search box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFF8FAFC),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: isMr ? 'नाव किंवा फोन नंबर शोधा...' : 'Search name or number...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF008069)),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: Color(0xFF008069), width: 1.5),
                ),
              ),
            ),
          ),

          // Action Tiles (New call link, New group call)
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF008069),
              child: Icon(Icons.link_rounded, color: Colors.white),
            ),
            title: Text(isMr ? 'कॉल लिंक तयार करा' : 'New call link', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text(
              isMr ? 'बजबळकर कृषी सल्ल्यासाठी लिंक शेअर करा' : 'Share a link for your Bajbalkar call',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateCallLinkScreen()),
              );
            },
          ),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF008069),
              child: Icon(Icons.group_add_rounded, color: Colors.white),
            ),
            title: Text(isMr ? 'नवीन ग्रुप कॉल' : 'New group call', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Text(
              isMr ? 'एकाच वेळी अनेक शेतकरी व तज्ज्ञांशी बोला' : 'Talk with multiple people at once',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NewGroupCallScreen()),
              );
            },
          ),
          const Divider(height: 1),

          // Contacts Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Text(
                  isMr ? 'बजबळकर ॲपवरील संपर्क' : 'Contacts on BRC App',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                ),
                const Spacer(),
                if (_isLoading)
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF008069))),
              ],
            ),
          ),

          // Contact List
          Expanded(
            child: _filteredContacts.isEmpty
                ? Center(child: Text(isMr ? 'कोणताही संपर्क सापडला नाही' : 'No contacts found'))
                : ListView.separated(
                    itemCount: _filteredContacts.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final c = _filteredContacts[index];
                      final name = c['name']?.toString() ?? c['displayName']?.toString() ?? (isMr ? 'शेतकरी' : 'Farmer');
                      final phone = c['phoneNumber']?.toString() ?? c['phone']?.toString() ?? '';
                      final initial = name.isNotEmpty ? name[0].toUpperCase() : 'S';

                      return ListTile(
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFFE8F5E9),
                          child: Text(
                            initial,
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069), fontSize: 16),
                          ),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        subtitle: Text(phone, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.call_rounded, color: Color(0xFF008069)),
                              tooltip: isMr ? 'व्हॉइस कॉल' : 'Voice Call',
                              onPressed: () => _startCall(contact: c, type: CallType.voice),
                            ),
                            IconButton(
                              icon: const Icon(Icons.videocam_rounded, color: Color(0xFF008069)),
                              tooltip: isMr ? 'व्हिडिओ कॉल' : 'Video Call',
                              onPressed: () => _startCall(contact: c, type: CallType.video),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
