import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../models/message_model.dart';
import '../state/chat_notifier.dart';
import 'chat_conversation_screen.dart';
import 'meta_ai_chat_screen.dart';
import 'new_chat_screen.dart';
import 'broadcast_list_screen.dart';
import 'starred_messages_screen.dart';
import '../../channels/screens/create_community_screen.dart';
import '../../groups/screens/create_group_screen.dart';
import '../../profile/screens/settings_screen.dart';
import '../../profile/screens/linked_devices_screen.dart';
import '../../../core/services/chat_media_service.dart';
import '../../updates/widgets/status_camera_preview_screen.dart';
import '../../auth/state/auth_notifier.dart';
import '../../advisory/screens/new_consultation_screen.dart';
import '../../advisory/screens/crop_health_screen.dart';
import '../../profile/screens/farmer_profile_screen.dart';
import '../../home/screens/nearby_services_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isSearching = false;
  String _selectedFilter = 'all';

  final List<String> _filters = ['all', 'unread', 'favourites', 'groups', 'consultants'];
  final List<String> _customFilters = [];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ChatNotifier>().fetchConversations();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _promptAddCustomFilter(bool isMr) {
    final textCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isMr ? 'नवीन फिल्टर जोडा' : 'Add custom filter'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: isMr ? 'उदा. तातडीचे, शेतकरी' : 'e.g. Urgent, Farm',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF008069),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final val = textCtrl.text.trim();
              if (val.isNotEmpty) {
                setState(() {
                  if (!_customFilters.contains(val)) {
                    _customFilters.add(val);
                  }
                  _selectedFilter = val;
                });
              }
              Navigator.pop(ctx);
            },
            child: Text(isMr ? 'जोडा' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _showConvOptions(BuildContext context, ChatNotifier chat, ConversationSummary c, String lang) {
    final isMr = lang == 'mr';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFFE8F5E9),
                    child: Text(
                      c.title.isNotEmpty ? c.title[0].toUpperCase() : '?',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      c.title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                chat.isPinned(c.id) ? Icons.push_pin_outlined : Icons.push_pin_rounded,
                color: const Color(0xFF008069),
              ),
              title: Text(chat.isPinned(c.id)
                  ? (isMr ? 'पिन काढा' : 'Unpin chat')
                  : (isMr ? 'पिन करा' : 'Pin chat')),
              onTap: () {
                Navigator.pop(ctx);
                chat.togglePin(c.id);
              },
            ),
            ListTile(
              leading: Icon(
                chat.isMuted(c.id) ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                color: const Color(0xFF64748B),
              ),
              title: Text(chat.isMuted(c.id)
                  ? (isMr ? 'अनम्यूट करा' : 'Unmute')
                  : (isMr ? 'म्यूट करा' : 'Mute')),
              onTap: () {
                Navigator.pop(ctx);
                chat.toggleMute(c.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(chat.isMuted(c.id)
                      ? (isMr ? '${c.title} आवाज चालू केला' : '${c.title} unmuted')
                      : (isMr ? '${c.title} म्यूट केला' : '${c.title} muted'))),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.archive_rounded, color: Color(0xFF64748B)),
              title: Text(isMr ? 'संग्रहित करा' : 'Archive chat'),
              onTap: () {
                Navigator.pop(ctx);
                chat.archiveConversation(c.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(isMr ? '${c.title} संग्रहित केले' : '${c.title} archived')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.cleaning_services_rounded, color: Colors.orange),
              title: Text(isMr ? 'चॅट साफ करा' : 'Clear chat'),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (diagCtx) => AlertDialog(
                    title: Text(isMr ? 'चॅट साफ करायचे?' : 'Clear chat?'),
                    content: Text(isMr
                        ? 'या संभाषणातील सर्व संदेश हटवले जातील.'
                        : 'All messages in this chat will be cleared.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(diagCtx),
                        child: Text(isMr ? 'रद्द करा' : 'Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(diagCtx);
                          chat.clearConversationMessages(c.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isMr ? 'चॅट साफ केले' : 'Chat cleared'),
                            ),
                          );
                        },
                        child: Text(isMr ? 'साफ करा' : 'Clear', style: const TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: Text(isMr ? 'चॅट हटवा' : 'Delete chat', style: const TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  builder: (diagCtx) => AlertDialog(
                    title: Text(isMr ? 'चॅट हटवायचे?' : 'Delete chat?'),
                    content: Text(isMr
                        ? 'हे संभाषण आणि सर्व संदेश कायमचे हटवले जातील.'
                        : 'This chat and all its messages will be permanently deleted.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(diagCtx),
                        child: Text(isMr ? 'रद्द करा' : 'Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(diagCtx);
                          chat.deleteConversation(c.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isMr ? 'चॅट हटवले' : 'Chat deleted'),
                            ),
                          );
                        },
                        child: Text(isMr ? 'हटवा' : 'Delete', style: const TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildQuickActionChip({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatNotifier>();
    final auth = context.watch<AuthNotifier>();
    final lang = auth.currentLanguage;
    final isMr = lang == 'mr';

    final allConversations = chat.conversations;
    final filteredConversations = allConversations.where((c) {
      if (_searchCtrl.text.trim().isNotEmpty) {
        final q = _searchCtrl.text.trim().toLowerCase();
        return c.title.toLowerCase().contains(q) || (c.lastMessageText?.toLowerCase().contains(q) ?? false);
      }
      if (_selectedFilter == 'unread') return c.unreadCount > 0;
      if (_selectedFilter == 'favourites') return chat.isPinned(c.id);
      if (_selectedFilter == 'groups') return c.type == 'Group';
      if (_selectedFilter == 'consultants') return c.type != 'Group';
      if (_customFilters.contains(_selectedFilter)) {
        final tag = _selectedFilter.toLowerCase();
        return c.title.toLowerCase().contains(tag) || (c.lastMessageText?.toLowerCase().contains(tag) ?? false);
      }
      return true;
    }).toList();

    // Pinned conversations at top
    filteredConversations.sort((a, b) {
      final aPinned = chat.isPinned(a.id) ? 1 : 0;
      final bPinned = chat.isPinned(b.id) ? 1 : 0;
      if (aPinned != bPinned) {
        return bPinned.compareTo(aPinned);
      }
      final aTime = a.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return Scaffold(
      appBar: _isSearching
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 1,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Color(0xFF008069)),
                onPressed: () {
                  setState(() {
                    _isSearching = false;
                    _searchCtrl.clear();
                  });
                },
              ),
              title: TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(color: Color(0xFF1E293B), fontSize: 16),
                decoration: InputDecoration(
                  hintText: isMr ? 'चॅट किंवा संपर्क शोधा...' : 'Search chats or contacts...',
                  hintStyle: const TextStyle(color: Colors.black45),
                  border: InputBorder.none,
                ),
                onChanged: (_) => setState(() {}),
              ),
              actions: [
                if (_searchCtrl.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                  ),
              ],
            )
          : AppBar(
              title: const Text(
                'बजबळकर रोपवाटिका',
                style: TextStyle(
                  color: Color(0xFF008069),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.3,
                ),
              ),
              backgroundColor: Colors.white,
              elevation: 0,
              actions: [
                // 1. Camera Icon
                IconButton(
                  icon: const Icon(Icons.camera_alt_outlined, color: Color(0xFF1E293B)),
                  tooltip: isMr ? 'कॅमेरा' : 'Camera',
                  onPressed: () async {
                    final photo = await ChatMediaService().pickFromCamera();
                    if (!context.mounted) return;
                    if (photo != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StatusCameraPreviewScreen(imageFile: photo),
                        ),
                      );
                    }
                  },
                ),
                // 2. Global Search Icon
                IconButton(
                  icon: const Icon(Icons.search, color: Color(0xFF1E293B)),
                  tooltip: isMr ? 'शोधा' : 'Search',
                  onPressed: () {
                    setState(() => _isSearching = true);
                  },
                ),
                // 3. 3-Dots Menu
                PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
            onSelected: (val) async {
              if (val == 'ask_question') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
                );
              } else if (val == 'my_crops') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FarmerProfileScreen()),
                );
              } else if (val == 'my_advisory') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CropHealthScreen()),
                );
              } else if (val == 'nearby') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NearbyServicesScreen()),
                );
              } else if (val == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              } else if (val == 'new_group') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
                );
              } else if (val == 'new_community') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateCommunityScreen()),
                );
              } else if (val == 'broadcast') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BroadcastListScreen()),
                );
              } else if (val == 'new_chat') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen()),
                );
              } else if (val == 'linked_devices') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LinkedDevicesScreen()),
                );
              } else if (val == 'starred') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StarredMessagesScreen()),
                );
              } else if (val == 'read_all') {
                await chat.markAllAsRead();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isMr ? 'सर्व मेसेज वाचले म्हणून चिन्हांकित केले' : 'All messages marked as read'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'ask_question',
                child: Row(
                  children: [
                    const Icon(Icons.eco_rounded, size: 20, color: Color(0xFF008069)),
                    const SizedBox(width: 12),
                    Text(isMr ? '🌱 प्रश्न विचारा' : '🌱 Ask a Question', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069))),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'my_crops',
                child: Row(
                  children: [
                    const Icon(Icons.agriculture_rounded, size: 20, color: Color(0xFF25D366)),
                    const SizedBox(width: 12),
                    Text(isMr ? '🌾 माझी पिके' : '🌾 My Crops'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'my_advisory',
                child: Row(
                  children: [
                    const Icon(Icons.health_and_safety_rounded, size: 20, color: Color(0xFF0284C7)),
                    const SizedBox(width: 12),
                    Text(isMr ? '📋 सल्ले व प्रिस्क्रिप्शन' : '📋 Advisory & Prescriptions'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'nearby',
                child: Row(
                  children: [
                    const Icon(Icons.near_me_rounded, size: 20, color: Color(0xFF7C3AED)),
                    const SizedBox(width: 12),
                    Text(isMr ? '📍 जवळपासच्या सेवा' : '📍 Nearby Services'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(value: 'new_group', child: Text(isMr ? 'नवीन गट' : 'New group')),
              PopupMenuItem(value: 'new_community', child: Text(isMr ? 'नवीन समुदाय' : 'New community')),
              PopupMenuItem(value: 'broadcast', child: Text(isMr ? 'प्रसारण यादी' : 'Broadcast list')),
              PopupMenuItem(value: 'linked_devices', child: Text(isMr ? 'जोडलेली उपकरणे' : 'Linked devices')),
              PopupMenuItem(value: 'starred', child: Text(isMr ? 'तारांकित मेसेज' : 'Starred')),
              PopupMenuItem(value: 'read_all', child: Text(isMr ? 'सर्व वाचले' : 'Read all')),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    const Icon(Icons.settings_outlined, size: 20, color: Color(0xFF1E293B)),
                    const SizedBox(width: 12),
                    Text(isMr ? 'सेटिंग्ज' : 'Settings', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Material(
        color: Colors.white,
        child: Column(
          children: [
          // ── WhatsApp Rounded Search Bar ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MetaAiChatScreen()),
                );
              },
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    // Meta AI gradient ring icon
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            Color(0xFF00C6FF),
                            Color(0xFF0072FF),
                            Color(0xFF9D50BB),
                            Color(0xFF6E48AA),
                            Color(0xFF00C6FF),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.all(1.5),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: const Icon(Icons.auto_awesome, size: 12, color: Color(0xFF6E48AA)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isMr ? 'मेटा AI ला विचारा किंवा शोधा' : 'Ask Meta AI or Search',
                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Agricultural Quick Actions Ribbon ──
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildQuickActionChip(
                  icon: Icons.eco,
                  label: isMr ? '🌱 प्रश्न विचारा' : '🌱 Ask Question',
                  color: const Color(0xFF008069),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NewConsultationScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                _buildQuickActionChip(
                  icon: Icons.agriculture,
                  label: isMr ? '🌾 माझी पिके' : '🌾 My Crops',
                  color: const Color(0xFF16A34A),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FarmerProfileScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                _buildQuickActionChip(
                  icon: Icons.health_and_safety,
                  label: isMr ? '📋 सल्ले व प्रिस्क्रिप्शन' : '📋 Advisory & Rx',
                  color: const Color(0xFF0284C7),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CropHealthScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                _buildQuickActionChip(
                  icon: Icons.near_me,
                  label: isMr ? '📍 जवळपास' : '📍 Nearby',
                  color: const Color(0xFF7C3AED),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NearbyServicesScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                _buildQuickActionChip(
                  icon: Icons.person_outline,
                  label: isMr ? '👤 प्रोफाइल' : '👤 Profile',
                  color: const Color(0xFF475569),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FarmerProfileScreen()),
                  ),
                ),
              ],
            ),
          ),

          // ── Filter Chips Bar ──
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _filters.length + _customFilters.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                if (idx == _filters.length + _customFilters.length) {
                  return ActionChip(
                    avatar: const Icon(Icons.add, size: 16, color: Color(0xFF008069)),
                    label: Text(isMr ? 'नवीन' : 'New'),
                    backgroundColor: const Color(0xFFF1F5F9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    onPressed: () => _promptAddCustomFilter(isMr),
                  );
                }

                final f = idx < _filters.length
                    ? _filters[idx]
                    : _customFilters[idx - _filters.length];
                final isSelected = _selectedFilter == f;
                final unreadCount = allConversations.where((c) => c.unreadCount > 0).length;

                String label;
                if (f == 'all') {
                  label = isMr ? 'सर्व' : 'All';
                } else if (f == 'unread') {
                  label = isMr
                      ? (unreadCount > 0 ? 'न वाचलेले $unreadCount' : 'न वाचलेले')
                      : (unreadCount > 0 ? 'Unread $unreadCount' : 'Unread');
                } else if (f == 'favourites') {
                  label = isMr ? 'आवडते' : 'Favourites';
                } else if (f == 'groups') {
                  label = isMr ? 'गट' : 'Groups';
                } else if (f == 'consultants') {
                  label = isMr ? 'सल्लागार' : 'Consultants';
                } else {
                  label = f;
                }

                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  selectedColor: const Color(0xFFD8FDD2),
                  backgroundColor: const Color(0xFFF1F5F9),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? const Color(0xFF008069) : const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFF25D366) : Colors.transparent,
                    width: 0.8,
                  ),
                  onSelected: (selected) {
                    setState(() => _selectedFilter = f);
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 4),

          // ── Pinned Meta AI Assistant Tile ──
          Material(
            color: Colors.transparent,
            child: ListTile(
              leading: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      Color(0xFF00C6FF),
                      Color(0xFF0072FF),
                      Color(0xFF9D50BB),
                      Color(0xFF6E48AA),
                      Color(0xFF00C6FF),
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Center(
                    child: Icon(Icons.auto_awesome, size: 26, color: Color(0xFF6E48AA)),
                  ),
                ),
              ),
              title: Row(
                children: [
                  Text(
                    isMr ? 'बजबळकर कृषी AI' : 'Bajbalkar Agri AI',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, size: 16, color: Color(0xFF6E48AA)),
                ],
              ),
              subtitle: Text(
                isMr ? 'कृषी तज्ञ प्रमाणित उपाय • त्वरित मार्गदर्शन' : 'Admin Verified Crop Solutions • Instant Remedies',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'AI Bot',
                  style: TextStyle(color: Color(0xFF6E48AA), fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MetaAiChatScreen()),
                );
              },
            ),
          ),
          const Divider(height: 1, indent: 76),

          // ── Conversations List ──
          Expanded(
            child: chat.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.secondary))
                : filteredConversations.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.chat_bubble_outline_rounded, size: 64, color: Color(0xFFCBD5E1)),
                            const SizedBox(height: 16),
                            Text(
                              isMr ? 'अजून कोणतेही चॅट सुरू केलेले नाही' : 'No chats started yet',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isMr ? 'सल्लागार किंवा शेतकऱ्यांशी बोलण्यासाठी खालील बटण दाबा' : 'Tap the button below to message agronomists or farmers',
                              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const NewChatScreen()),
                                );
                              },
                              icon: const Icon(Icons.chat_rounded, size: 18),
                              label: Text(isMr ? 'नवीन संभाषण सुरू करा' : 'Start New Chat'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.secondary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredConversations.length,
                        itemBuilder: (context, index) {
                          final c = filteredConversations[index];
                          final timeStr = c.lastMessageTime != null
                              ? DateFormat('hh:mm a').format(c.lastMessageTime!)
                              : '';
                          final isGroup = c.type == 'Group';

                          return Material(
                            color: Colors.transparent,
                            child: GestureDetector(
                              onLongPress: () => _showConvOptions(context, chat, c, lang),
                              child: ListTile(
                                leading: Stack(
                                  children: [
                                    CircleAvatar(
                                      radius: 26,
                                      backgroundColor: isGroup ? const Color(0xFFE0F2FE) : const Color(0xFFE8F5E9),
                                      child: Icon(
                                        isGroup ? Icons.group_rounded : Icons.person_rounded,
                                        color: isGroup ? const Color(0xFF0284C7) : AppColors.primary,
                                        size: 26,
                                      ),
                                    ),
                                    if (chat.isPinned(c.id))
                                      Positioned(
                                        bottom: 0, right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF008069), shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.push_pin_rounded, size: 10, color: Colors.white),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                    if (chat.isMuted(c.id))
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Icon(Icons.volume_off_rounded, size: 14, color: Color(0xFF94A3B8)),
                                      ),
                                  ],
                                ),
                                subtitle: Text(
                                  c.lastMessageText ?? (isMr ? 'नवीन संभाषण सुरू करा...' : 'Start a new chat...'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      timeStr,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.unreadCount > 0 ? AppColors.secondary : const Color(0xFF94A3B8),
                                        fontWeight: c.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (c.unreadCount > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: chat.isMuted(c.id) ? const Color(0xFF94A3B8) : AppColors.secondary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '${c.unreadCount}',
                                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatConversationScreen(conversation: c),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
}
