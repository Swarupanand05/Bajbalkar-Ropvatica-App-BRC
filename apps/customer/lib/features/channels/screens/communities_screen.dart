import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../auth/state/auth_notifier.dart';
import '../../chat/state/chat_notifier.dart';
import '../../chat/models/message_model.dart';
import '../../chat/screens/chat_conversation_screen.dart';
import 'create_community_screen.dart';

class CommunitiesScreen extends StatefulWidget {
  const CommunitiesScreen({super.key});

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  List<dynamic> _communities = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchCommunities();
  }

  Future<void> _fetchCommunities() async {
    if (_communities.isEmpty) {
      setState(() => _isLoading = true);
    }
    final apiClient = context.read<ChatNotifier>().apiClient;
    try {
      final res = await apiClient.get(ApiEndpoints.groups);
      if (res.statusCode == 200 && res.data is List) {
        if (mounted) {
          setState(() {
            _communities = res.data;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching communities: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openCommunityGroup(Map<String, dynamic> groupData) {
    final id = groupData['id']?.toString() ?? 'comm_${DateTime.now().millisecondsSinceEpoch}';
    final name = groupData['name']?.toString() ?? groupData['title']?.toString() ?? 'कृषी समुदाय';

    final conv = ConversationSummary(
      id: id,
      title: name,
      type: 'Group',
      lastMessageText: groupData['description']?.toString() ?? 'समुदायामध्ये आपले स्वागत आहे',
      lastMessageTime: DateTime.now(),
      unreadCount: 0,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatConversationScreen(conversation: conv),
      ),
    );
  }

  void _openCreateCommunity() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const CreateCommunityScreen()),
    );

    if (result != null && mounted) {
      setState(() {
        _communities.insert(0, {
          'id': result['id'],
          'name': result['name'],
          'description': result['description'],
          'membersCount': 1,
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isMr ? 'समुदाय' : 'Communities',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: isMr ? 'रिफ्रेश करा' : 'Refresh',
            onPressed: _fetchCommunities,
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Material(
        color: Colors.transparent,
        child: RefreshIndicator(
          color: const Color(0xFF008069),
          onRefresh: _fetchCommunities,
          child: ListView(
            children: [
              // ── Top Action: New Community ───────────────────────────
              Material(
                color: Colors.white,
                child: ListTile(
                  leading: Stack(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.groups_rounded, color: Colors.grey, size: 28),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Color(0xFF008069),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add, size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  title: Text(
                    isMr ? 'नवीन समुदाय' : 'New community',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Text(
                    isMr
                        ? 'शेतकरी व सहकाऱ्यांना एकत्र आणण्यासाठी नवीन समुदाय सुरू करा'
                        : 'Start a new community to bring farmers and colleagues together',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  onTap: _openCreateCommunity,
                ),
              ),

              const Divider(height: 1),
              const SizedBox(height: 10),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator(color: Color(0xFF008069))),
                )
              else if (_communities.isEmpty)
                // ── WhatsApp Official Empty State ───────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8F5E9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.diversity_3_rounded,
                          size: 60,
                          color: Color(0xFF008069),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        isMr ? 'समुदायाशी जोडलेले रहा' : 'Stay connected with a community',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isMr
                            ? 'समुदाय विविध विषयांवरील ग्रूप्सना एकत्र आणतात आणि सल्लागारांच्या अधिकृत घोषणा एकाच ठिकाणी मिळवणे सोपे करतात. तुम्ही सुरू केलेले किंवा जोडलेले समुदाय येथे दिसतील.'
                            : 'Communities bring related groups together and make it easy to get official updates. Any communities you create or join will appear here.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _openCreateCommunity,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF008069),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                          elevation: 2,
                        ),
                        child: Text(
                          isMr ? 'समुदाय सुरू करा' : 'Start your community',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                )
              else
                // ── Active Communities List with Accessible Groups ─────
                ..._communities.map((comm) {
                  final title = comm['name']?.toString() ?? comm['title']?.toString() ?? (isMr ? 'कृषी समुदाय' : 'Agri Community');
                  final description = comm['description']?.toString() ?? (isMr ? 'बजबळकर अधिकृत शेतकरी समुदाय' : 'Bajbalkar official farmer community');
                  final memberCount = comm['participantCount'] ?? comm['membersCount'] ?? 1;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: Colors.white,
                    child: Column(
                      children: [
                        // Community Header Card
                        ListTile(
                          leading: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: const Color(0xFF005C4B),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.nature_people_rounded, color: Colors.white, size: 28),
                          ),
                          title: Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          subtitle: Text(
                            '$description • $memberCount ${isMr ? 'सदस्य' : 'members'}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                          onTap: () => _openCommunityGroup(comm),
                        ),
                        const Divider(height: 1, indent: 72),

                        // Subgroup 1: Official Announcements Group
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.campaign_rounded, color: Color(0xFF008069), size: 22),
                          ),
                          title: Text(
                            isMr ? 'घोषणा व अधिकृत सूचना' : 'Announcements',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Text(
                            isMr ? 'सल्लागारांकडून नवीन मार्गदर्शक सूचना व अपडेट्स' : 'Guidelines and official updates from consultants',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                          onTap: () => _openCommunityGroup({
                            'id': '${comm['id']}_announcements',
                            'name': isMr ? '$title • घोषणा' : '$title • Announcements',
                            'description': isMr ? 'अधिकृत घोषणा व कृषी सूचना' : 'Official announcements and updates',
                          }),
                        ),

                        // Subgroup 2: Discussion Group
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.forum_rounded, color: Color(0xFF475569), size: 22),
                          ),
                          title: Text(
                            isMr ? 'शेतकरी चर्चा मंच' : 'General Discussion',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          subtitle: Text(
                            isMr ? 'पिकांविषयी प्रश्न विचारा आणि अनुभव शेअर करा' : 'Ask crop questions and share experiences',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                          onTap: () => _openCommunityGroup({
                            'id': '${comm['id']}_discussion',
                            'name': isMr ? '$title • चर्चा मंच' : '$title • Discussion',
                            'description': isMr ? 'शेतकरी मुक्त चर्चा व सल्ला मंच' : 'Farmer open discussion and advice',
                          }),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
