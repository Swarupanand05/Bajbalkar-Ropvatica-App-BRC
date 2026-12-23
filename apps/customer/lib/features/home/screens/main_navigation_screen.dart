import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../chat/screens/chat_list_screen.dart';
import '../../chat/screens/new_chat_screen.dart';
import '../../chat/screens/meta_ai_chat_screen.dart';
import '../../chat/state/chat_notifier.dart';
import '../../updates/screens/updates_screen.dart';
import '../../updates/widgets/create_status_screen.dart';
import '../../channels/screens/communities_screen.dart';
import '../../calling/screens/call_history_screen.dart';
import '../../calling/screens/new_call_screen.dart';
import '../../calling/screens/call_screen.dart';
import '../../calling/state/call_notifier.dart';
import '../../calling/models/call_models.dart';
import '../../../core/services/chat_media_service.dart';
import '../../../core/localization/app_strings.dart';
import '../../auth/state/auth_notifier.dart';
import '../../updates/widgets/status_camera_preview_screen.dart';
import '../../updates/state/status_notifier.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  static const _screens = [
    ChatListScreen(),
    UpdatesScreen(),
    CommunitiesScreen(),
    CallHistoryScreen(),
  ];

  Widget? _buildFab(String lang) {
    switch (_currentIndex) {
      case 0: // Chats
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.small(
              heroTag: 'meta_ai_fab',
              backgroundColor: Colors.white,
              elevation: 3,
              tooltip: lang == 'mr' ? 'मेटा AI विचारा' : 'Ask Meta AI',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MetaAiChatScreen()),
                );
              },
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF6E48AA), Color(0xFF00C6FF)],
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Center(
                    child: Icon(Icons.auto_awesome, size: 16, color: Color(0xFF6E48AA)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FloatingActionButton(
              heroTag: 'new_chat_fab',
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tooltip: lang == 'mr' ? 'नवीन चॅट' : 'New Chat',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NewChatScreen()),
                );
              },
              child: const Icon(Icons.mark_chat_unread_rounded, size: 26),
            ),
          ],
        );
      case 1: // Updates
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.small(
              heroTag: 'text_status_fab',
              backgroundColor: const Color(0xFFE2E8F0),
              foregroundColor: const Color(0xFF1E293B),
              elevation: 2,
              tooltip: lang == 'mr' ? 'मजकूर स्टेटस' : 'Text Status',
              onPressed: () async {
                final result = await Navigator.push<Map<String, dynamic>>(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateStatusScreen()),
                );
                if (result != null && context.mounted) {
                  final text = result['text'] as String? ?? '';
                  final color = result['color'] as Color? ?? const Color(0xFF008069);
                  await context.read<StatusNotifier>().publishTextStatus(text, color);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(lang == 'mr' ? 'मजकूर स्टेटस जोडला गेला!' : 'Status updated!'),
                        backgroundColor: const Color(0xFF008069),
                      ),
                    );
                  }
                }
              },
              child: const Icon(Icons.edit, size: 20),
            ),
            const SizedBox(height: 12),
            FloatingActionButton(
              heroTag: 'camera_status_fab',
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tooltip: lang == 'mr' ? 'कॅमेरा स्टेटस' : 'Camera Status',
              onPressed: () async {
                final mediaService = ChatMediaService();
                final photo = await mediaService.pickFromCamera();
                if (!context.mounted) return;
                if (photo != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StatusCameraPreviewScreen(
                        imageFile: photo,
                        onSendStatus: (caption, privacy, excludeIds, includeIds, chips) async {
                          await context.read<StatusNotifier>().publishMediaStatus(
                            photo,
                            caption,
                            privacy: privacy,
                            privacyExcludeIds: excludeIds,
                            privacyIncludeIds: includeIds,
                            actionChips: chips,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(lang == 'mr' ? 'फोटो स्टेटस जोडला गेला!' : 'Photo status posted!'),
                                backgroundColor: const Color(0xFF008069),
                              ),
                            );
                          }
                        },
                      ),

                    ),
                  );
                }
              },
              child: const Icon(Icons.camera_alt_rounded, size: 26),
            ),
          ],
        );
      case 3: // Calls
        return FloatingActionButton(
          heroTag: 'new_call_fab',
          backgroundColor: const Color(0xFF25D366),
          foregroundColor: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          tooltip: lang == 'mr' ? 'नवीन कॉल' : 'New Call',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewCallScreen()),
            );
          },
          child: const Icon(Icons.add_call, size: 26),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final call = context.watch<CallNotifier>();
    final lang = auth.currentLanguage;

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          if (call.status == CallStatus.ringing && call.incomingCallData != null)
            _buildIncomingCallBanner(context, call, lang),
        ],
      ),
      floatingActionButton: _buildFab(lang),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey.shade200, width: 0.8),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            indicatorColor: const Color(0xFFD8FDD2),
            labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
              (states) => TextStyle(
                fontSize: 12,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.bold
                    : FontWeight.w500,
                color: states.contains(WidgetState.selected)
                    ? const Color(0xFF008069)
                    : const Color(0xFF64748B),
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
              (states) => IconThemeData(
                size: 24,
                color: states.contains(WidgetState.selected)
                    ? const Color(0xFF008069)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            backgroundColor: Colors.white,
            elevation: 0,
            height: 65,
            destinations: [
              // 1. Chats — dynamic unread badge
              NavigationDestination(
                icon: Builder(builder: (ctx) {
                  final unread = ctx.watch<ChatNotifier>().totalUnreadCount;
                  return Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    backgroundColor: const Color(0xFF25D366),
                    child: const Icon(Icons.chat_bubble_outline_rounded),
                  );
                }),
                selectedIcon: Builder(builder: (ctx) {
                  final unread = ctx.watch<ChatNotifier>().totalUnreadCount;
                  return Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    backgroundColor: const Color(0xFF25D366),
                    child: const Icon(Icons.chat_bubble_rounded),
                  );
                }),
                label: AppStrings.tr('chats', lang: lang),
              ),
              // 2. Updates (Status + Channels)
              NavigationDestination(
                icon: const Badge(
                  isLabelVisible: true,
                  smallSize: 8,
                  backgroundColor: Color(0xFF25D366),
                  child: Icon(Icons.update_rounded),
                ),
                selectedIcon: const Badge(
                  isLabelVisible: true,
                  smallSize: 8,
                  backgroundColor: Color(0xFF25D366),
                  child: Icon(Icons.update_rounded),
                ),
                label: AppStrings.tr('updates', lang: lang),
              ),
              // 3. Communities
              NavigationDestination(
                icon: const Icon(Icons.groups_outlined),
                selectedIcon: const Icon(Icons.groups_rounded),
                label: AppStrings.tr('communities', lang: lang),
              ),
              // 4. Calls
              NavigationDestination(
                icon: const Icon(Icons.call_outlined),
                selectedIcon: const Icon(Icons.call_rounded),
                label: AppStrings.tr('calls', lang: lang),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingCallBanner(BuildContext context, CallNotifier call, String lang) {
    final isMr = lang == 'mr';
    final data = call.incomingCallData;
    final typeStr = data?['type']?.toString().toLowerCase() ?? '';
    final isVideo = typeStr.contains('video');

    return Positioned(
      top: 12,
      left: 12,
      right: 12,
      child: SafeArea(
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF1E293B),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.3), width: 1.5),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: isVideo ? const Color(0xFF6E48AA) : const Color(0xFF008069),
                  child: Icon(
                    isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isMr ? 'रोपवाटिका कॉलिंग...' : 'Ropvatika Incoming Call...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isVideo
                            ? (isMr ? 'व्हिडिओ कॉल' : 'Video Call')
                            : (isMr ? 'ऑडिओ कॉल' : 'Audio Call'),
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // Decline button
                IconButton(
                  icon: const CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.red,
                    child: Icon(Icons.call_end_rounded, color: Colors.white, size: 20),
                  ),
                  onPressed: () => call.declineCall(),
                ),
                const SizedBox(width: 6),
                // Answer button
                IconButton(
                  icon: const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFF25D366),
                    child: Icon(Icons.call_rounded, color: Colors.white, size: 20),
                  ),
                  onPressed: () {
                    call.answerIncomingCall(isVideo: isVideo);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CallScreen(isVideo: isVideo)),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
