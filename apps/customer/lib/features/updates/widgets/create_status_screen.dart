import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/state/auth_notifier.dart';
import '../models/status_models.dart';
import 'status_privacy_selector_sheet.dart';
import 'status_action_chips_picker.dart';

class CreateStatusScreen extends StatefulWidget {
  const CreateStatusScreen({super.key});

  @override
  State<CreateStatusScreen> createState() => _CreateStatusScreenState();
}

class _CreateStatusScreenState extends State<CreateStatusScreen> {
  final TextEditingController _controller = TextEditingController();
  int _colorIndex = 0;
  StatusPrivacy _privacy = StatusPrivacy.myContacts;
  List<String> _privacyExcludeIds = [];
  List<String> _privacyIncludeIds = [];
  List<StatusActionChip> _actionChips = [];

  final List<Color> _backgroundColors = [
    const Color(0xFF008069),
    const Color(0xFF673AB7),
    const Color(0xFFE91E63),
    const Color(0xFF1E88E5),
    const Color(0xFFE65100),
    const Color(0xFF263238),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _backgroundColors[_colorIndex];
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: currentColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // Action chips button
          GestureDetector(
            onTap: () async {
              final result = await StatusActionChipsPicker.show(
                context, initialChips: _actionChips, isMr: isMr);
              if (result != null) setState(() => _actionChips = result);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  const Text('🎯', style: TextStyle(fontSize: 18)),
                  if (_actionChips.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(left: 2),
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: Color(0xFF4CAF50), shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.palette_rounded, color: Colors.white),
            tooltip: 'Change color',
            onPressed: () {
              setState(() {
                _colorIndex = (_colorIndex + 1) % _backgroundColors.length;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.text_fields_rounded, color: Colors.white),
            tooltip: 'Change font',
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: isMr ? 'स्टेटस टाका...' : 'Type a status...',
                      hintStyle: const TextStyle(color: Colors.white60),
                      border: InputBorder.none,
                    ),
                    autofocus: true,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Privacy pill button
                  GestureDetector(
                    onTap: () async {
                      final result = await StatusPrivacySelectorSheet.show(
                        context, initialPrivacy: _privacy,
                        initialContactIds: _privacy == StatusPrivacy.myContactsExcept ? _privacyExcludeIds : _privacyIncludeIds,
                        isMr: isMr);
                      if (result != null) {
                        setState(() {
                          _privacy = result.privacy;
                          if (result.privacy == StatusPrivacy.myContactsExcept) {
                            _privacyExcludeIds = result.contactIds; _privacyIncludeIds = [];
                          } else if (result.privacy == StatusPrivacy.onlyShareWith) {
                            _privacyIncludeIds = result.contactIds; _privacyExcludeIds = [];
                          } else {
                            _privacyExcludeIds = []; _privacyIncludeIds = [];
                          }
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_outline, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(_privacy.label(isMr: isMr),
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                          const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 14),
                        ],
                      ),
                    ),
                  ),

                  FloatingActionButton(
                    backgroundColor: Colors.white,
                    foregroundColor: currentColor,
                    onPressed: () {
                      final text = _controller.text.trim();
                      if (text.isNotEmpty) {
                        Navigator.pop(context, {
                          'text': text,
                          'color': currentColor,
                          'privacy': _privacy,
                          'privacyExcludeIds': _privacyExcludeIds,
                          'privacyIncludeIds': _privacyIncludeIds,
                          'actionChips': _actionChips,
                        });
                      }
                    },
                    child: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
