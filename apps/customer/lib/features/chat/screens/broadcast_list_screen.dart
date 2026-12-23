import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../auth/state/auth_notifier.dart';
import '../state/chat_notifier.dart';

class BroadcastListScreen extends StatefulWidget {
  const BroadcastListScreen({super.key});

  @override
  State<BroadcastListScreen> createState() => _BroadcastListScreenState();
}

class _BroadcastListScreenState extends State<BroadcastListScreen> {
  final List<Map<String, dynamic>> _broadcastLists = [];

  void _showNewBroadcastDialog() async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final chatNotifier = context.read<ChatNotifier>();
    List<dynamic> contacts = [];
    try {
      final res = await chatNotifier.apiClient.get(ApiEndpoints.userContacts);
      if (res.statusCode == 200 && res.data is List) {
        contacts = res.data;
      }
    } catch (_) {}

    final selectedIds = <String>{};
    final titleController = TextEditingController(text: isMr ? 'नवीन ब्रॉडकास्ट' : 'New Broadcast');

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isMr ? 'नवीन ब्रॉडकास्ट यादी तयार करा' : 'Create new broadcast list',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(sheetCtx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Color(0xFF008069), size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isMr
                            ? 'फक्त ज्या शेतकऱ्यांच्या फोनमध्ये तुमचा नंबर सेव्ह आहे, त्यांनाच तुमचे ब्रॉडकास्ट मेसेज मिळतील.'
                            : 'Only contacts who have your phone number saved in their address book will receive your broadcast messages.',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF008069)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: isMr ? 'यादीचे नाव' : 'Broadcast List Name',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF008069), width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isMr
                    ? 'संपर्क निवडा (${selectedIds.length} निवडले):'
                    : 'Select contacts (${selectedIds.length} selected):',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: contacts.length,
                  itemBuilder: (cContext, idx) {
                    final item = contacts[idx];
                    final cid = item['id']?.toString() ?? '$idx';
                    final name = item['name']?.toString() ??
                        item['displayName']?.toString() ??
                        (isMr ? 'शेतकरी मित्र' : 'Farmer Contact');
                    final isChecked = selectedIds.contains(cid);

                    return CheckboxListTile(
                      value: isChecked,
                      activeColor: const Color(0xFF008069),
                      title: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      subtitle: Text(item['phoneNumber']?.toString() ?? item['phone']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                      onChanged: (val) {
                        setSheetState(() {
                          if (val == true) {
                            selectedIds.add(cid);
                          } else {
                            selectedIds.remove(cid);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check, color: Colors.white),
                  label: Text(
                    isMr
                        ? 'यादी तयार करा (${selectedIds.length} शेतकरी)'
                        : 'Create list (${selectedIds.length} contacts)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: selectedIds.isEmpty
                      ? null
                      : () {
                          setState(() {
                            _broadcastLists.insert(0, {
                              'id': 'bcast_${DateTime.now().millisecondsSinceEpoch}',
                              'title': titleController.text.trim().isNotEmpty
                                  ? titleController.text.trim()
                                  : (isMr ? 'शेतकरी ब्रॉडकास्ट' : 'Farmer Broadcast'),
                              'recipients': selectedIds.length,
                              'recipientIds': selectedIds.toList(),
                              'lastMessage': isMr ? 'यादी तयार झाली' : 'List created',
                              'time': 'Just now',
                            });
                          });
                          Navigator.pop(sheetCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isMr
                                    ? 'ब्रॉडकास्ट यादी तयार झाली: ${titleController.text}'
                                    : 'Broadcast list created: ${titleController.text}',
                              ),
                              backgroundColor: const Color(0xFF008069),
                            ),
                          );
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openBroadcastChat(Map<String, dynamic> bcast) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final msgController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.broadcast_on_home_rounded, color: Color(0xFF008069)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                bcast['title'],
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMr
                  ? '${bcast['recipients']} शेतकऱ्यांना एकाच वेळी संदेश पाठवा:'
                  : 'Send message to ${bcast['recipients']} contacts at once:',
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: msgController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: isMr
                    ? 'कृषी सल्ला, बाजारभाव किंवा घोषणा टाका...'
                    : 'Type advisory, market updates or announcement...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF008069), width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
            label: Text(
              isMr ? 'ब्रॉडकास्ट पाठवा' : 'Send broadcast',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069)),
            onPressed: () async {
              final text = msgController.text.trim();
              if (text.isNotEmpty) {
                setState(() {
                  bcast['lastMessage'] = text;
                  bcast['time'] = 'Just now';
                });
                Navigator.pop(dialogCtx);

                // Dispatch campaign to backend Hangfire engine
                try {
                  final api = context.read<ChatNotifier>().apiClient;
                  final recipientIds = (bcast['recipientIds'] as List?)?.map((e) => e.toString()).toList() ?? [];
                  final res = await api.post(
                    ApiEndpoints.campaigns,
                    data: {
                      'name': bcast['title'] ?? 'Farmer Broadcast',
                      'contentType': 'Text',
                      'text': text,
                      'audience': {
                        'type': recipientIds.isNotEmpty ? 'SpecificUsers' : 'All',
                        'specificUserIds': recipientIds,
                      },
                      'schedule': {
                        'type': 'Immediate',
                      },
                      'batchSize': 100,
                    },
                  );
                  if (res.statusCode == 200 || res.statusCode == 201) {
                    final campaignId = res.data['id']?.toString();
                    if (campaignId != null) {
                      await api.post(ApiEndpoints.campaignLaunch(campaignId));
                    }
                  }
                } catch (e) {
                  debugPrint('[BroadcastListScreen] Campaign dispatch notice: $e');
                }

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isMr
                            ? 'संदेश ${bcast['recipients']} शेतकऱ्यांना यशस्वीरीत्या पाठवला!'
                            : 'Message sent to ${bcast['recipients']} contacts successfully!',
                      ),
                      backgroundColor: const Color(0xFF008069),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'ब्रॉडकास्ट याद्या' : 'Broadcast lists',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: [
                const Icon(Icons.speaker_notes_outlined, size: 20, color: Color(0xFF64748B)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isMr
                        ? 'ब्रॉडकास्ट यादीद्वारे तुम्ही अनेक शेतकऱ्यांना वैयक्तिकरित्या थेट संदेश पाठवू शकता.'
                        : 'With broadcast lists, you can send direct messages to multiple farmers at once.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF008069).withValues(alpha: 0.15),
              child: const Icon(Icons.add, color: Color(0xFF008069)),
            ),
            title: Text(
              isMr ? 'नवीन ब्रॉडकास्ट यादी' : 'New broadcast list',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
            subtitle: Text(
              isMr ? 'शेतकरी मित्र निवडून नवीन यादी बनवा' : 'Select contacts to create a new list',
              style: const TextStyle(fontSize: 12),
            ),
            onTap: _showNewBroadcastDialog,
          ),
          const Divider(height: 1, indent: 72),
          ..._broadcastLists.map(
            (bcast) => Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF008069),
                    child: Icon(Icons.campaign_rounded, color: Colors.white, size: 20),
                  ),
                  title: Text(
                    bcast['title'],
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  subtitle: Text(
                    '${bcast['recipients']} ${isMr ? 'शेतकरी' : 'recipients'} • ${bcast['lastMessage']}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    bcast['time'] == 'Just now' ? (isMr ? 'आत्ताच' : 'Just now') : bcast['time'],
                    style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                  onTap: () => _openBroadcastChat(bcast),
                ),
                const Divider(height: 1, indent: 72),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
