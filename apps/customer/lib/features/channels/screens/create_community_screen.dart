import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../../groups/state/group_notifier.dart';
import '../../chat/state/chat_notifier.dart';

class CreateCommunityScreen extends StatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _submitCommunity() async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isMr ? 'कृपया समुदायाचे नाव प्रविष्ट करा' : 'Please enter community name')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final groupNotifier = context.read<GroupNotifier>();

    try {
      // Create announcement group for this community
      final groupId = await groupNotifier.createGroup(
        name: isMr ? '$name • घोषणा व सूचना' : '$name • Announcements',
        description: _descController.text.trim().isNotEmpty
            ? _descController.text.trim()
            : (isMr ? 'बजबळकर रोपवाटिका शेतकरी समुदाय अधिकृत घोषणा ग्रुप' : 'Bajbalkar farmer community announcements group'),
        participantUserIds: [],
      );

      if (!mounted) return;
      if (groupId != null) {
        context.read<ChatNotifier>().fetchConversations();
        Navigator.pop(context, {
          'id': groupId,
          'name': name,
          'description': _descController.text.trim(),
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isMr ? 'नवीन समुदाय "$name" तयार झाला!' : 'New community "$name" created!'),
            backgroundColor: const Color(0xFF008069),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isMr ? 'त्रुटी आली: $e' : 'An error occurred: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'नवीन समुदाय' : 'New community',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: const Color(0xFF008069),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              // Community Avatar with Camera badge
              Stack(
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.groups_rounded, size: 52, color: Color(0xFF64748B)),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFF008069),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Community Name
              TextField(
                controller: _nameController,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  labelText: isMr ? 'समुदायाचे नाव' : 'Community name',
                  hintText: isMr ? 'उदा. सांगोला डाळिंब बागायतदार मंच' : 'e.g. Sangola Pomegranate Farmers',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF008069), width: 1.5),
                  ),
                  prefixIcon: const Icon(Icons.groups_outlined, color: Color(0xFF008069)),
                ),
              ),

              const SizedBox(height: 20),

              // Community Description
              TextField(
                controller: _descController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: isMr ? 'समुदायाचे वर्णन' : 'Community description',
                  hintText: isMr ? 'या समुदायाचा उद्देश आणि शेतकरी मित्रांसाठी नियम लिहा...' : 'Write the community goals and guidelines...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF008069), width: 1.5),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFF008069), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isMr
                            ? 'समुदाय तयार केल्यावर आपोआप एक अधिकृत "घोषणा व सूचना" ग्रुप तयार होईल, ज्यातून तुम्ही शेकडो शेतकऱ्यांना एकाच वेळी मार्गदर्शन करू शकता.'
                            : 'Creating a community will automatically create an official Announcements group to broadcast updates to all members.',
                        style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Create CTA Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitCommunity,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          isMr ? 'समुदाय तयार करा' : 'Create Community',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
