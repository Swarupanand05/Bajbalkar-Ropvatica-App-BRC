import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/database/chat_database_helper.dart';
import '../../auth/state/auth_notifier.dart';
import '../../chat/models/message_model.dart';
import '../../chat/screens/chat_conversation_screen.dart';
import '../../chat/state/chat_notifier.dart';
import '../models/group_models.dart';
import '../state/group_notifier.dart';
import 'group_invite_screen.dart';
import 'group_settings_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  final ConversationSummary conversation;

  const GroupInfoScreen({super.key, required this.conversation});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  bool _isLoading = true;
  String _searchQuery = '';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final notifier = context.read<GroupNotifier>();
    await notifier.fetchGroupDetails(widget.conversation.id);
    if (mounted) setState(() => _isLoading = false);
  }

  void _editGroupName(GroupDetails group, bool isMr) {
    final controller = TextEditingController(text: group.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'ग्रुपचे नाव बदला' : 'Edit group name', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isMr ? 'नवीन नाव प्रविष्ट करा' : 'Enter new name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069)),
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                Navigator.pop(ctx);
                await context.read<GroupNotifier>().updateGroupDetails(group.id, name: newName);
                if (mounted) setState(() {});
              }
            },
            child: Text(isMr ? 'जतन करा' : 'Save', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _editGroupDescription(GroupDetails group, bool isMr) {
    final controller = TextEditingController(text: group.description ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'ग्रुपचे वर्णन संपादित करा' : 'Edit group description', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isMr ? 'वर्णन लिहा...' : 'Add a description...',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069)),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<GroupNotifier>().updateGroupDetails(group.id, description: controller.text.trim());
              if (mounted) setState(() {});
            },
            child: Text(isMr ? 'जतन करा' : 'Save', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showMuteDialog(bool isMr) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(
          isMr ? 'सूचना म्यूट करा' : 'Mute notifications',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        children: [
          ListTile(
            title: Text(isMr ? '८ तास' : '8 hours'),
            onTap: () {
              context.read<ChatNotifier>().toggleMute(widget.conversation.id);
              Navigator.pop(ctx);
            },
          ),
          ListTile(
            title: Text(isMr ? '१ आठवडा' : '1 week'),
            onTap: () {
              context.read<ChatNotifier>().toggleMute(widget.conversation.id);
              Navigator.pop(ctx);
            },
          ),
          ListTile(
            title: Text(isMr ? 'नेहमी' : 'Always'),
            onTap: () {
              context.read<ChatNotifier>().toggleMute(widget.conversation.id);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _showParticipantBottomSheet(GroupDetails group, GroupParticipant participant, bool isMr, String currentUserId) {
    final isCallerAdmin = group.isUserAdmin(currentUserId);
    final isTargetAdmin = participant.isAdmin;
    final name = participant.displayName ?? (participant.phoneNumber ?? participant.userId);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF008069),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          if (participant.phoneNumber != null)
                            Text(participant.phoneNumber!, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Option 1: Direct Message
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF008069)),
                title: Text(isMr ? '$name ला मेसेज करा' : 'Message $name'),
                onTap: () {
                  Navigator.pop(ctx);
                  final directConv = ConversationSummary(
                    id: participant.userId,
                    type: 'Direct',
                    title: name,
                    lastMessageText: '',
                    lastMessageTime: DateTime.now(),
                    unreadCount: 0,
                    isOnline: true,
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ChatConversationScreen(conversation: directConv)),
                  );
                },
              ),

              // Option 2: Make or Dismiss Admin (if caller is Admin)
              if (isCallerAdmin)
                ListTile(
                  leading: Icon(
                    isTargetAdmin ? Icons.remove_moderator_rounded : Icons.security_rounded,
                    color: const Color(0xFF008069),
                  ),
                  title: Text(
                    isTargetAdmin
                        ? (isMr ? 'अॅडमिन पदावरून काढा' : 'Dismiss as admin')
                        : (isMr ? 'ग्रुप अॅडमिन बनवा' : 'Make group admin'),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final newRole = isTargetAdmin ? 'member' : 'admin';
                    await context.read<GroupNotifier>().updateParticipantRole(group.id, participant.userId, newRole);
                    if (mounted) setState(() {});
                  },
                ),

              // Option 3: Remove from group (if caller is Admin)
              if (isCallerAdmin)
                ListTile(
                  leading: const Icon(Icons.person_remove_rounded, color: Colors.red),
                  title: Text(
                    isMr ? '$name ला ग्रुपमधून काढा' : 'Remove $name',
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: Text(isMr ? 'सदस्य काढायचा का?' : 'Remove participant?'),
                        content: Text(
                          isMr
                              ? 'तुम्हाला खरंच $name ला या ग्रुपमधून काढायचे आहे का?'
                              : 'Are you sure you want to remove $name from this group?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(c, true),
                            child: Text(isMr ? 'काढा' : 'Remove', style: const TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await context.read<GroupNotifier>().removeParticipant(group.id, participant.userId);
                      if (mounted) setState(() {});
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exitGroup(GroupDetails group, bool isMr, String currentUserId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isMr ? '"${group.name}" ग्रुपमधून बाहेर पडायचे का?' : 'Exit "${group.name}" group?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          isMr
              ? 'तुम्ही या ग्रुपमधून बाहेर पडल्यानंतर या ग्रुपमध्ये नवीन मेसेज पाठवू शकणार नाही.'
              : 'Only group admins will be notified that you left the group. You will no longer be able to send messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMr ? 'बाहेर पडा' : 'Exit Group', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<GroupNotifier>().leaveGroup(group.id, currentUserId);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'तुम्ही ग्रुपमधून बाहेर पडलात' : 'You left the group'),
          ),
        );
      }
    }
  }

  Future<void> _deleteGroup(GroupDetails group, bool isMr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isMr ? '"${group.name}" ग्रुप हटवायचा का?' : 'Delete "${group.name}" group?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          isMr
              ? 'या ग्रुपमधील सर्व मेसेज आणि मीडिया तुमच्या डिव्हाइसवरून कायमचे हटवले जातील.'
              : 'Messages and media will be permanently deleted from this device and chat list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMr ? 'ग्रुप हटवा' : 'Delete Group', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // 1. Delete on backend
      await context.read<GroupNotifier>().deleteGroup(group.id);
      // 2. Delete from local SQLite and ChatNotifier
      await context.read<ChatNotifier>().deleteConversation(group.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'ग्रुप यशस्वीरित्या हटवला' : 'Group deleted successfully'),
          ),
        );
        // Pop back to Chat List screen (pop GroupInfo, then pop ConversationScreen)
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  Future<void> _disbandGroup(GroupDetails group, bool isMr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isMr ? 'ग्रुप विसर्जित करायचा का?' : 'Disband group for everyone?',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        content: Text(
          isMr
              ? 'हे केल्याने ग्रुप सर्व सदस्यांसाठी बंद होईल आणि कायमचा नष्ट होईल.'
              : 'This action will dissolve the group for all participants permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMr ? 'विसर्जित करा' : 'Disband Group', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<GroupNotifier>().deleteGroup(group.id, disband: true);
      await context.read<ChatNotifier>().deleteConversation(group.id);
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  Future<void> _clearChat(bool isMr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isMr ? 'चॅट साफ करायची का?' : 'Clear chat?'),
        content: Text(
          isMr
              ? 'तुम्हाला या ग्रुपमधील सर्व मेसेज साफ करायचे आहेत का? तुम्ही ग्रुपमध्ये राहाल.'
              : 'Are you sure you want to clear messages in this group? You will remain a participant.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isMr ? 'साफ करा' : 'Clear Chat', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await context.read<ChatNotifier>().clearConversationMessages(widget.conversation.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isMr ? 'चॅट साफ केली' : 'Chat cleared')),
        );
      }
    }
  }

  void _navigateToAddParticipants(GroupDetails group, bool isMr) async {
    final chatNotifier = context.read<ChatNotifier>();
    List<Map<String, dynamic>> contacts = [];
    try {
      final res = await chatNotifier.apiClient.get(ApiEndpoints.userContacts);
      if (res.statusCode == 200 && res.data is List) {
        contacts = (res.data as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (_) {
      contacts = await ChatDatabaseHelper.instance.getPhoneContacts(registeredOnly: true);
    }

    final existingUserIds = group.activeParticipants.map((p) => p.userId).toSet();
    final available = contacts.where((c) => !existingUserIds.contains(c['id']?.toString())).toList();

    if (!mounted) return;
    final selectedIds = <String>{};

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isMr ? 'नवीन सदस्य जोडा' : 'Add participants',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: available.isEmpty
                    ? Center(
                        child: Text(
                          isMr ? 'सर्व संपर्क आधीच ग्रुपमध्ये आहेत' : 'All contacts already in group',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : ListView.builder(
                        itemCount: available.length,
                        itemBuilder: (cCtx, i) {
                          final c = available[i];
                          final id = c['id']?.toString() ?? '$i';
                          final name = isMr ? (c['nameMr'] ?? c['name'] ?? 'संपर्क') : (c['nameEn'] ?? c['name'] ?? 'Contact');
                          final phone = c['phone'] ?? c['phoneNumber'] ?? '';
                          final isSel = selectedIds.contains(id);

                          return CheckboxListTile(
                            value: isSel,
                            activeColor: const Color(0xFF008069),
                            title: Text(name),
                            subtitle: Text(phone),
                            onChanged: (val) {
                              setSheetState(() {
                                if (val == true) {
                                  selectedIds.add(id);
                                } else {
                                  selectedIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
              if (available.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008069),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: selectedIds.isEmpty
                        ? null
                        : () async {
                            Navigator.pop(ctx);
                            await context.read<GroupNotifier>().addParticipants(group.id, selectedIds.toList());
                            if (mounted) setState(() {});
                          },
                    child: Text(
                      isMr ? 'जोडा (${selectedIds.length})' : 'Add (${selectedIds.length})',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';
    final currentUserId = context.watch<AuthNotifier>().user?.id ?? '';
    final groupNotifier = context.watch<GroupNotifier>();
    final group = groupNotifier.getGroup(widget.conversation.id) ??
        GroupDetails(
          id: widget.conversation.id,
          name: widget.conversation.title,
          participants: [],
          createdAt: DateTime.now(),
        );

    final isUserActive = group.isUserActive(currentUserId);
    final isUserAdmin = group.isUserAdmin(currentUserId);
    final isUserOwner = group.createdBy == currentUserId || group.participants.any((p) => p.userId == currentUserId && p.isOwner);

    final activeParticipants = group.activeParticipants;
    final filteredParticipants = _searchQuery.isEmpty
        ? activeParticipants
        : activeParticipants.where((p) {
            final name = (p.displayName ?? p.phoneNumber ?? p.userId).toLowerCase();
            return name.contains(_searchQuery.toLowerCase());
          }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                // WhatsApp Large Header with Avatar & Title
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  backgroundColor: const Color(0xFF008069),
                  foregroundColor: Colors.white,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      group.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: const Color(0xFF005C4B),
                          child: Center(
                            child: Hero(
                              tag: 'avatar_${widget.conversation.id}',
                              child: const Icon(Icons.groups_rounded, size: 100, color: Colors.white70),
                            ),
                          ),
                        ),
                        // Gradient Overlay
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    if (group.canUserEditInfo(currentUserId))
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: Colors.white),
                        tooltip: 'Edit Name',
                        onPressed: () => _editGroupName(group, isMr),
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      onSelected: (val) {
                        if (val == 'clear') {
                          _clearChat(isMr);
                        } else if (val == 'exit' && isUserActive) {
                          _exitGroup(group, isMr, currentUserId);
                        } else if (val == 'delete' && !isUserActive) {
                          _deleteGroup(group, isMr);
                        }
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: 'clear',
                          child: Text(isMr ? 'चॅट साफ करा' : 'Clear chat'),
                        ),
                        if (isUserActive)
                          PopupMenuItem(
                            value: 'exit',
                            child: Text(isMr ? 'ग्रुपमधून बाहेर पडा' : 'Exit group', style: const TextStyle(color: Colors.red)),
                          ),
                        if (!isUserActive)
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(isMr ? 'ग्रुप हटवा' : 'Delete group', style: const TextStyle(color: Colors.red)),
                          ),
                      ],
                    ),
                  ],
                ),

                // Group Description & Details Card
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isMr ? 'ग्रुपचे वर्णन' : 'Group description',
                              style: const TextStyle(color: Color(0xFF008069), fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            if (group.canUserEditInfo(currentUserId))
                              InkWell(
                                onTap: () => _editGroupDescription(group, isMr),
                                child: const Icon(Icons.edit, size: 16, color: Color(0xFF008069)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (group.description != null && group.description!.isNotEmpty)
                              ? group.description!
                              : (isMr ? 'कोणतेही वर्णन दिलेले नाही.' : 'No description added yet.'),
                          style: TextStyle(color: Colors.grey.shade800, fontSize: 14, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isMr
                              ? 'ग्रुप तयार केला: ${_formatDate(group.createdAt)}'
                              : 'Group created: ${_formatDate(group.createdAt)}',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 10)),

                // Action Tiles Card (Mute, Disappearing, Group Settings)
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.notifications_outlined, color: Color(0xFF64748B)),
                          title: Text(isMr ? 'सूचना म्यूट करा' : 'Mute notifications', style: const TextStyle(fontSize: 15)),
                          trailing: Switch(
                            value: context.watch<ChatNotifier>().isMuted(widget.conversation.id),
                            activeColor: const Color(0xFF008069),
                            onChanged: (_) => _showMuteDialog(isMr),
                          ),
                          onTap: () => _showMuteDialog(isMr),
                        ),
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.timer_outlined, color: Color(0xFF64748B)),
                          title: Text(isMr ? 'मेसेज आपोआप नाहीसे होणे' : 'Disappearing messages', style: const TextStyle(fontSize: 15)),
                          subtitle: Text(
                            group.disappearingMessagesDuration == 86400
                                ? (isMr ? '२४ तास' : '24 hours')
                                : group.disappearingMessagesDuration == 604800
                                    ? (isMr ? '७ दिवस' : '7 days')
                                    : (isMr ? 'बंद' : 'Off'),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => GroupSettingsScreen(group: group)),
                            );
                          },
                        ),
                        if (isUserAdmin) ...[
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.settings_outlined, color: Color(0xFF64748B)),
                            title: Text(
                              isMr ? 'ग्रुप सेटिंग्ज' : 'Group settings',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              isMr ? 'मेसेज आणि माहिती संपादनाचे अधिकार' : 'Send message and edit permissions',
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => GroupSettingsScreen(group: group)),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 10)),

                // Participants Header & Search
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isMr
                              ? '${activeParticipants.length} सदस्य'
                              : '${activeParticipants.length} participants',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF334155)),
                        ),
                        IconButton(
                          icon: Icon(_isSearching ? Icons.close : Icons.search, color: Colors.grey.shade700, size: 22),
                          onPressed: () {
                            setState(() {
                              _isSearching = !_isSearching;
                              if (!_isSearching) _searchQuery = '';
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                if (_isSearching)
                  SliverToBoxAdapter(
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: isMr ? 'सदस्य शोधा...' : 'Search participants...',
                          prefixIcon: const Icon(Icons.search, color: Color(0xFF008069)),
                          border: InputBorder.none,
                        ),
                        onChanged: (val) => setState(() => _searchQuery = val),
                      ),
                    ),
                  ),

                // Add Participants & Invite Link Row
                if (isUserActive && (isUserAdmin || group.whoCanAddMembers == 'all'))
                  SliverToBoxAdapter(
                    child: Container(
                      color: Colors.white,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF008069),
                              radius: 20,
                              child: Icon(Icons.person_add_alt_1_rounded, color: Colors.white, size: 20),
                            ),
                            title: Text(
                              isMr ? 'सदस्य जोडा' : 'Add participants',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                            onTap: () => _navigateToAddParticipants(group, isMr),
                          ),
                          const Divider(height: 1, indent: 64),
                          ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE2E8F0),
                              radius: 20,
                              child: Icon(Icons.link_rounded, color: Color(0xFF334155), size: 20),
                            ),
                            title: Text(
                              isMr ? 'लिंकद्वारे आमंत्रित करा' : 'Invite via link',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => GroupInviteScreen(group: group)),
                              );
                            },
                          ),
                          const Divider(height: 1),
                        ],
                      ),
                    ),
                  ),

                // Participants List
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, idx) {
                      final p = filteredParticipants[idx];
                      final isMe = p.userId == currentUserId;
                      final name = isMe
                          ? (isMr ? 'तुम्ही' : 'You')
                          : (p.displayName ?? (p.phoneNumber ?? 'User ${p.userId.substring(0, p.userId.length > 5 ? 5 : p.userId.length)}'));

                      return Container(
                        color: Colors.white,
                        child: Column(
                          children: [
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isMe ? const Color(0xFF008069) : Colors.grey.shade200,
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                                  style: TextStyle(
                                    color: isMe ? Colors.white : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: TextStyle(
                                        fontWeight: isMe ? FontWeight.bold : FontWeight.w500,
                                        fontSize: 15,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (p.isAdmin)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8F5E9),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: const Color(0xFF008069).withOpacity(0.4)),
                                      ),
                                      child: Text(
                                        isMr ? 'ग्रुप अॅडमिन' : 'Group Admin',
                                        style: const TextStyle(
                                          color: Color(0xFF008069),
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: p.phoneNumber != null
                                  ? Text(p.phoneNumber!, style: TextStyle(color: Colors.grey.shade600, fontSize: 12))
                                  : null,
                              onTap: isMe ? null : () => _showParticipantBottomSheet(group, p, isMr, currentUserId),
                            ),
                            if (idx < filteredParticipants.length - 1) const Divider(height: 1, indent: 64),
                          ],
                        ),
                      );
                    },
                    childCount: filteredParticipants.length,
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 14)),

                // Bottom Action Buttons (Exit Group / Delete Group / Disband)
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    child: Column(
                      children: [
                        if (isUserActive)
                          ListTile(
                            leading: const Icon(Icons.exit_to_app_rounded, color: Colors.red),
                            title: Text(
                              isMr ? 'ग्रुपमधून बाहेर पडा' : 'Exit group',
                              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            onTap: () => _exitGroup(group, isMr, currentUserId),
                          ),
                        if (!isUserActive)
                          ListTile(
                            leading: const Icon(Icons.delete_forever_rounded, color: Colors.red),
                            title: Text(
                              isMr ? 'ग्रुप कायमचा हटवा' : 'Delete group',
                              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            onTap: () => _deleteGroup(group, isMr),
                          ),
                        if (isUserOwner) ...[
                          const Divider(height: 1, indent: 56),
                          ListTile(
                            leading: const Icon(Icons.warning_amber_rounded, color: Colors.red),
                            title: Text(
                              isMr ? 'सर्व सदस्यांसाठी ग्रुप विसर्जित करा' : 'Disband group for everyone',
                              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            onTap: () => _disbandGroup(group, isMr),
                          ),
                        ],
                        const Divider(height: 1, indent: 56),
                        ListTile(
                          leading: const Icon(Icons.thumb_down_alt_outlined, color: Colors.red),
                          title: Text(
                            isMr ? 'ग्रुपची तक्रार नोंदवा' : 'Report group',
                            style: const TextStyle(color: Colors.red, fontSize: 15),
                          ),
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(isMr ? 'तक्रार नोंदवण्यात आली आहे' : 'Group reported')),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
