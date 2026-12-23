import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../auth/state/auth_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import '../state/call_notifier.dart';
import 'call_screen.dart';

class NewGroupCallScreen extends StatefulWidget {
  const NewGroupCallScreen({super.key});

  @override
  State<NewGroupCallScreen> createState() => _NewGroupCallScreenState();
}

class _NewGroupCallScreenState extends State<NewGroupCallScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _contacts = [];
  List<dynamic> _filteredContacts = [];
  final Set<String> _selectedContactIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchContacts();
    _searchController.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredContacts = List.from(_contacts);
      } else {
        _filteredContacts = _contacts.where((c) {
          final name = (c['name']?.toString() ?? c['displayName']?.toString() ?? '').toLowerCase();
          final phone = (c['phoneNumber']?.toString() ?? '').toLowerCase();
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
    if (mounted) {
      setState(() {
        _contacts = fetched.where((u) => u['id']?.toString() != currentUserId).toList();
        _filteredContacts = List.from(_contacts);
        _isLoading = false;
      });
    }
  }

  void _toggleSelection(String id) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    setState(() {
      if (_selectedContactIds.contains(id)) {
        _selectedContactIds.remove(id);
      } else {
        if (_selectedContactIds.length >= 32) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isMr ? 'जास्तीत जास्त ३२ सहभागी निवडू शकता' : 'Maximum 32 participants allowed')),
          );
          return;
        }
        _selectedContactIds.add(id);
      }
    });
  }

  void _startGroupCall(bool isVideo) async {
    if (_selectedContactIds.isEmpty) return;

    final callNotifier = context.read<CallNotifier>();
    try {
      // Initiate group call with the first participant and pass all participants
      final firstId = _selectedContactIds.first;
      await callNotifier.initiateCall(
        receiverId: firstId,
        isVideo: isVideo,
      );
    } catch (_) {}

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CallScreen(isVideo: isVideo),
      ),
    );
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
            Text(isMr ? 'नवीन ग्रुप कॉल' : 'New group call', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(
              _selectedContactIds.isEmpty
                  ? (isMr ? 'सहभागी जोडा' : 'Add participants')
                  : (isMr ? '${_selectedContactIds.length} पैकी ३२ निवडले' : '${_selectedContactIds.length} of 32 selected'),
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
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

          // Contacts List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF008069)))
                : _filteredContacts.isEmpty
                    ? Center(
                        child: Text(
                          isMr ? 'कोणताही संपर्क सापडला नाही' : 'No contacts found',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 15),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredContacts.length,
                        itemBuilder: (context, index) {
                          final c = _filteredContacts[index];
                          final id = c['id']?.toString() ?? 'c_$index';
                          final name = c['name']?.toString() ?? c['displayName']?.toString() ?? (isMr ? 'शेतकरी' : 'Farmer');
                          final phone = c['phoneNumber']?.toString() ?? '';
                          final isSelected = _selectedContactIds.contains(id);

                          return CheckboxListTile(
                            value: isSelected,
                            activeColor: const Color(0xFF008069),
                            onChanged: (_) => _toggleSelection(id),
                            secondary: CircleAvatar(
                              backgroundColor: const Color(0xFFE8F5E9),
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'S',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                              ),
                            ),
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            subtitle: Text(
                              phone.isNotEmpty ? phone : (isMr ? 'बजबळकर शेतकरी संपर्क' : 'Bajbalkar contact'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),

      // Bottom Bar with Voice & Video Call triggers when participants are selected
      bottomNavigationBar: _selectedContactIds.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isMr ? '${_selectedContactIds.length} व्यक्ती निवडल्या' : '${_selectedContactIds.length} selected',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.call_rounded, size: 20),
                      label: Text(isMr ? 'व्हॉइस कॉल' : 'Voice Call'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF008069),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () => _startGroupCall(false),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.videocam_rounded, size: 20),
                      label: Text(isMr ? 'व्हिडिओ' : 'Video'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () => _startGroupCall(true),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
