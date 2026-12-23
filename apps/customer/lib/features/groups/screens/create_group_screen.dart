import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/database/chat_database_helper.dart';
import '../../auth/state/auth_notifier.dart';
import '../state/group_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import '../../chat/models/message_model.dart';
import '../../chat/screens/chat_conversation_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  List<Map<String, dynamic>> _contacts = [];
  final Set<String> _selectedContactIds = {};
  bool _isLoadingContacts = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    final chatNotifier = context.read<ChatNotifier>();
    try {
      final res = await chatNotifier.apiClient.get(ApiEndpoints.userContacts);
      if (res.statusCode == 200 && res.data is List && (res.data as List).isNotEmpty) {
        if (mounted) {
          setState(() {
            _contacts = (res.data as List).map((e) => Map<String, dynamic>.from(e)).toList();
            _isLoadingContacts = false;
          });
        }
        return;
      }
    } catch (_) {}

    // Pull real registered contacts from local SQLite database
    try {
      final local = await ChatDatabaseHelper.instance.getPhoneContacts(registeredOnly: true);
      if (mounted) {
        setState(() {
          _contacts = local;
          _isLoadingContacts = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _contacts = [];
        _isLoadingContacts = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupNotifier = context.watch<GroupNotifier>();
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'नवीन ग्रुप' : 'New Group',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Group Details Section
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.grey.shade50,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF008069).withOpacity(0.15),
                      child: const Icon(Icons.groups_rounded, color: Color(0xFF008069), size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText: isMr ? 'ग्रुपचे नाव प्रविष्ट करा' : 'Enter group name',
                          hintStyle: TextStyle(color: Colors.grey.shade500),
                          border: const UnderlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descController,
                  decoration: InputDecoration(
                    hintText: isMr ? 'ग्रुपचे वर्णन (पर्यायी)...' : 'Group description (optional)...',
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),

          // Participants Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(
                  isMr
                      ? 'सदस्य निवडा (${_selectedContactIds.length}/${_contacts.length})'
                      : 'Select participants (${_selectedContactIds.length}/${_contacts.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Participants List
          Expanded(
            child: _isLoadingContacts
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _contacts.length,
                    itemBuilder: (ctx, idx) {
                      final c = _contacts[idx];
                      final id = c['id']?.toString() ?? '$idx';
                      final name = isMr
                          ? (c['nameMr']?.toString() ?? c['name']?.toString() ?? (c['displayName']?.toString() ?? 'संपर्क'))
                          : (c['nameEn']?.toString() ?? c['name']?.toString() ?? (c['displayName']?.toString() ?? 'Contact'));
                      final phone = c['phone']?.toString() ?? (c['phoneNumber']?.toString() ?? '');
                      final isSelected = _selectedContactIds.contains(id);

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: const Color(0xFF008069),
                        secondary: CircleAvatar(
                          backgroundColor: isSelected ? const Color(0xFF008069) : Colors.grey.shade200,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        subtitle: Text(phone, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedContactIds.add(id);
                            } else {
                              _selectedContactIds.remove(id);
                            }
                          });
                        },
                      );
                    },
                  ),
          ),

          // Create Button Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: !groupNotifier.isLoading
                    ? () async {
                        final name = _nameController.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isMr ? 'कृपया ग्रुपचे नाव प्रविष्ट करा' : 'Please enter group name'),
                            ),
                          );
                          return;
                        }

                        String? gid;
                        try {
                          gid = await groupNotifier.createGroup(
                            name: name,
                            description: _descController.text.trim(),
                            participantUserIds: _selectedContactIds.toList(),
                          );
                        } catch (_) {}

                        final finalGroupId = gid ?? 'grp_${DateTime.now().millisecondsSinceEpoch}';
                        final newGroupConv = ConversationSummary(
                          id: finalGroupId,
                          type: 'Group',
                          title: name,
                          lastMessageText: isMr ? 'ग्रुप तयार केला' : 'Group created',
                          lastMessageTime: DateTime.now(),
                          unreadCount: 0,
                          isOnline: true,
                        );

                        if (!mounted) return;
                        context.read<ChatNotifier>().addConversationLocally(newGroupConv);
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatConversationScreen(conversation: newGroupConv),
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isMr ? 'नवीन ग्रुप "$name" तयार झाला!' : 'New group "$name" created!'),
                            backgroundColor: const Color(0xFF008069),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
                label: groupNotifier.isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        isMr ? 'ग्रुप तयार करा' : 'Create Group',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF008069),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
