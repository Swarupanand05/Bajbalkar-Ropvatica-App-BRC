import 'package:flutter/material.dart';
import '../../../core/database/chat_database_helper.dart';
import '../models/status_models.dart';

/// Result returned by the status privacy selector sheet.
class StatusPrivacyResult {
  final StatusPrivacy privacy;
  final List<String> contactIds;
  StatusPrivacyResult(this.privacy, this.contactIds);
}

/// A beautiful dark-theme bottom-sheet for selecting per-post status privacy.
/// Supports three tiers and optional contact multi-select for restricted modes.
class StatusPrivacySelectorSheet extends StatefulWidget {
  final StatusPrivacy initialPrivacy;
  final List<String> initialContactIds;
  final bool isMr;

  const StatusPrivacySelectorSheet({
    super.key,
    this.initialPrivacy = StatusPrivacy.myContacts,
    this.initialContactIds = const [],
    this.isMr = false,
  });

  static Future<StatusPrivacyResult?> show(
    BuildContext context, {
    StatusPrivacy initialPrivacy = StatusPrivacy.myContacts,
    List<String> initialContactIds = const [],
    bool isMr = false,
  }) {
    return showModalBottomSheet<StatusPrivacyResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatusPrivacySelectorSheet(
        initialPrivacy: initialPrivacy,
        initialContactIds: initialContactIds,
        isMr: isMr,
      ),
    );
  }

  @override
  State<StatusPrivacySelectorSheet> createState() => _StatusPrivacySelectorSheetState();
}

class _StatusPrivacySelectorSheetState extends State<StatusPrivacySelectorSheet> {
  late StatusPrivacy _selected;
  final Set<String> _selectedContacts = {};

  List<Map<String, dynamic>> _contacts = [];

  @override
  void initState() {
    super.initState();
    _selected = widget.initialPrivacy;
    _selectedContacts.addAll(widget.initialContactIds);
    _loadRealContacts();
  }

  Future<void> _loadRealContacts() async {
    final contacts = await ChatDatabaseHelper.instance.getPhoneContacts();
    if (mounted) {
      setState(() {
        _contacts = contacts;
      });
    }
  }

  bool get _showContactList =>
      _selected == StatusPrivacy.myContactsExcept || _selected == StatusPrivacy.onlyShareWith;

  @override
  Widget build(BuildContext context) {
    final isMr = widget.isMr;
    final mq = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: mq.size.height * (_showContactList ? 0.85 : 0.55),
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF111B21),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, color: Color(0xFF00A884), size: 22),
                const SizedBox(width: 10),
                Text(
                  isMr ? 'स्टेटस कोण पाहू शकते' : 'Who can see your status',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),

          // Privacy Options
          _PrivacyTile(
            icon: Icons.people_rounded,
            title: isMr ? 'माझे संपर्क' : 'My contacts',
            subtitle: isMr ? 'आपल्या सर्व संपर्कांना दाखवले जाईल' : 'Visible to all your contacts',
            selected: _selected == StatusPrivacy.myContacts,
            onTap: () => setState(() { _selected = StatusPrivacy.myContacts; _selectedContacts.clear(); }),
          ),
          _PrivacyTile(
            icon: Icons.person_remove_outlined,
            title: isMr ? 'यांच्या व्यतिरिक्त सर्व…' : 'My contacts except…',
            subtitle: isMr ? 'निवडलेले संपर्क वगळता सर्व पाहतील' : 'Visible to all contacts except selected',
            selected: _selected == StatusPrivacy.myContactsExcept,
            onTap: () => setState(() => _selected = StatusPrivacy.myContactsExcept),
          ),
          _PrivacyTile(
            icon: Icons.person_add_outlined,
            title: isMr ? 'फक्त यांच्यासोबत…' : 'Only share with…',
            subtitle: isMr ? 'केवळ निवडलेल्या संपर्कांना दाखवले जाईल' : 'Visible only to selected contacts',
            selected: _selected == StatusPrivacy.onlyShareWith,
            onTap: () => setState(() => _selected = StatusPrivacy.onlyShareWith),
          ),

          // Contact Multi-Select (when restricted mode selected)
          if (_showContactList) ...[
            const Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    _selected == StatusPrivacy.myContactsExcept
                        ? Icons.remove_circle_outline
                        : Icons.check_circle_outline,
                    color: const Color(0xFF00A884),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _selected == StatusPrivacy.myContactsExcept
                        ? (isMr ? 'हे संपर्क वगळा:' : 'Exclude these contacts:')
                        : (isMr ? 'हे संपर्क निवडा:' : 'Include only these contacts:'),
                    style: const TextStyle(
                      color: Color(0xFF00A884),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_selectedContacts.length} ${isMr ? 'निवडले' : 'selected'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: _contacts.length,
                itemBuilder: (_, i) {
                  final c = _contacts[i];
                  final id = (c['id'] ?? c['phone'] ?? '$i').toString();
                  final name = (c['name'] ?? '').toString();
                  final phone = (c['phone'] ?? '').toString();
                  final isChosen = _selectedContacts.contains(id);
                  return CheckboxListTile(
                    dense: true,
                    value: isChosen,
                    activeColor: const Color(0xFF00A884),
                    checkColor: Colors.white,
                    title: Text(name.isNotEmpty ? name : phone, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    subtitle: Text(phone, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    secondary: CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFF2A3942),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(color: Color(0xFF00A884), fontWeight: FontWeight.bold),
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedContacts.add(id);
                        } else {
                          _selectedContacts.remove(id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ],

          // Done Button
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + mq.viewInsets.bottom),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A884),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    StatusPrivacyResult(_selected, _selectedContacts.toList()),
                  );
                },
                child: Text(
                  isMr ? 'पूर्ण झाले' : 'Done',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _PrivacyTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? const Color(0xFF00A884).withOpacity(0.08) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF00A884).withOpacity(0.15) : const Color(0xFF2A3942),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: selected ? const Color(0xFF00A884) : Colors.white54, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(
                    color: selected ? const Color(0xFF00A884) : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  )),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded, color: Color(0xFF00A884), size: 22),
          ],
        ),
      ),
    );
  }
}
