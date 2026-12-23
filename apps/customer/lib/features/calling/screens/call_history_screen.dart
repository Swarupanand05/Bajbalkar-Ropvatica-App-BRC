import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/call_models.dart';
import '../state/call_notifier.dart';
import 'call_screen.dart';
import 'create_call_link_screen.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<CallNotifier>().fetchHistory();
    });
  }

  void _callAgain(CallRecord record) async {
    final isVideo = record.type == CallType.video;
    try {
      await context.read<CallNotifier>().initiateCall(
        receiverId: record.receiverId,
        isVideo: isVideo,
      );
    } catch (_) {}

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CallScreen(isVideo: isVideo)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final call = context.watch<CallNotifier>();
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'कॉल' : 'Calls',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Material(
        color: Colors.transparent,
        child: ListView(
          children: [
            // Create Call Link Section
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF008069),
              child: Icon(Icons.link_rounded, color: Colors.white),
            ),
            title: Text(
              isMr ? 'कॉल लिंक तयार करा' : 'Create call link',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: Text(
              isMr ? 'बजबळकर कृषी सल्ल्यासाठी व्हिडिओ लिंक शेअर करा' : 'Share a link for your Bajbalkar call',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateCallLinkScreen()),
              );
            },
          ),
          const Divider(height: 1),

          // Recent Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'अलीकडील' : 'Recent',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
            ),
          ),

          if (call.callHistory.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Column(
                children: [
                  Icon(Icons.phone_missed_rounded, size: 54, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(
                    isMr ? 'कॉल इतिहास रिकामा आहे' : 'No recent calls',
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isMr
                        ? 'शेतकरी किंवा कृषी सल्लागारांशी बोलण्यासाठी खालील कॉल बटण दाबा'
                        : 'To start calling contacts on Bajbalkar app, tap the call button below',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  ),
                ],
              ),
            )
          else
            ...call.callHistory.map((item) {
              final isVideo = item.type == CallType.video;
              final isMissed = item.status == CallStatus.missed;
              final timeStr = DateFormat('dd MMM, hh:mm a').format(item.startedAt);
              final calleeName = item.receiverName ?? (isMr ? 'ज्ञानेश्वर बजबळकर' : 'Dnyaneshwar Bajbalkar');

              return ListTile(
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFFE8F5E9),
                  child: Text(
                    calleeName.isNotEmpty ? calleeName[0].toUpperCase() : 'B',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069), fontSize: 16),
                  ),
                ),
                title: Text(
                  calleeName,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: isMissed ? Colors.red.shade700 : const Color(0xFF1E293B),
                  ),
                ),
                subtitle: Row(
                  children: [
                    Icon(
                      isMissed ? Icons.call_missed : (item.status == CallStatus.declined ? Icons.call_end : Icons.call_made),
                      size: 15,
                      color: isMissed ? Colors.red : const Color(0xFF008069),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$timeStr${item.durationSeconds > 0 ? " (${item.durationSeconds}s)" : ""}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: Icon(
                    isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                    color: const Color(0xFF008069),
                  ),
                  onPressed: () => _callAgain(item),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
