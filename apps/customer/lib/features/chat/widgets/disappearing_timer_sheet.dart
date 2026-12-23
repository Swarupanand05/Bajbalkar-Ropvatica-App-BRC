import 'package:flutter/material.dart';

/// Describes a per-conversation disappearing timer option.
class DisappearingTimerOption {
  final String value; // 'off', '24h', '7d', '90d'
  final String emoji;
  final String labelEn;
  final String labelMr;
  final String descEn;
  final String descMr;

  const DisappearingTimerOption({
    required this.value,
    required this.emoji,
    required this.labelEn,
    required this.labelMr,
    required this.descEn,
    required this.descMr,
  });
}

const _kTimerOptions = <DisappearingTimerOption>[
  DisappearingTimerOption(
    value: '24h',
    emoji: '⏱',
    labelEn: '24 hours',
    labelMr: '२४ तास',
    descEn: 'New messages disappear 24 hours after they are sent.',
    descMr: 'पाठवल्यानंतर २४ तासांनी नवीन संदेश नाहीसे होतील.',
  ),
  DisappearingTimerOption(
    value: '7d',
    emoji: '📅',
    labelEn: '7 days',
    labelMr: '७ दिवस',
    descEn: 'New messages disappear 7 days after they are sent.',
    descMr: 'पाठवल्यानंतर ७ दिवसांनी नवीन संदेश नाहीसे होतील.',
  ),
  DisappearingTimerOption(
    value: '90d',
    emoji: '🗓',
    labelEn: '90 days',
    labelMr: '९० दिवस',
    descEn: 'New messages disappear 90 days after they are sent.',
    descMr: 'पाठवल्यानंतर ९० दिवसांनी नवीन संदेश नाहीसे होतील.',
  ),
  DisappearingTimerOption(
    value: 'off',
    emoji: '🔕',
    labelEn: 'Off',
    labelMr: 'बंद',
    descEn: 'Messages will not disappear automatically.',
    descMr: 'संदेश आपोआप नाहीसे होणार नाहीत.',
  ),
];

/// WhatsApp-style disappearing messages timer bottom sheet.
/// Shows 4 options: 24 hours, 7 days, 90 days, Off.
/// Returns the selected timer value string (or null if dismissed).
class DisappearingTimerSheet extends StatefulWidget {
  final String currentTimer; // 'off', '24h', '7d', '90d'
  final bool isMr;
  final String conversationTitle;

  const DisappearingTimerSheet({
    super.key,
    this.currentTimer = 'off',
    this.isMr = false,
    this.conversationTitle = '',
  });

  static Future<String?> show(
    BuildContext context, {
    String currentTimer = 'off',
    bool isMr = false,
    String conversationTitle = '',
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DisappearingTimerSheet(
        currentTimer: currentTimer,
        isMr: isMr,
        conversationTitle: conversationTitle,
      ),
    );
  }

  @override
  State<DisappearingTimerSheet> createState() => _DisappearingTimerSheetState();
}

class _DisappearingTimerSheetState extends State<DisappearingTimerSheet> {
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentTimer;
  }

  @override
  Widget build(BuildContext context) {
    final isMr = widget.isMr;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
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
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),

          // Header area
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMr ? 'गायब होणारे संदेश' : 'Disappearing messages',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111B21)),
                ),
                const SizedBox(height: 4),
                if (widget.conversationTitle.isNotEmpty)
                  Text(
                    widget.conversationTitle,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF008069), fontWeight: FontWeight.w600),
                  ),
                const SizedBox(height: 6),
                Text(
                  isMr
                      ? 'सक्रिय केल्यावर, नवीन संदेश निवडलेल्या वेळानंतर दोन्ही बाजूंनी नाहीसे होतील.'
                      : 'When enabled, new messages will disappear from this chat after the selected duration — from both sides.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
                ),
              ],
            ),
          ),

          const Divider(height: 24),

          // Timer options
          ..._kTimerOptions.map((opt) {
            final isSelected = _selected == opt.value;
            return InkWell(
              onTap: () => setState(() => _selected = opt.value),
              child: Container(
                color: isSelected ? const Color(0xFF008069).withOpacity(0.06) : Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    // Emoji badge
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF008069).withOpacity(0.12)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected
                            ? Border.all(color: const Color(0xFF008069), width: 1.5)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(opt.emoji, style: const TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMr ? opt.labelMr : opt.labelEn,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? const Color(0xFF008069) : const Color(0xFF111B21),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isMr ? opt.descMr : opt.descEn,
                            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), height: 1.3),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF008069), size: 24),
                  ],
                ),
              ),
            );
          }),

          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF008069),
                      side: const BorderSide(color: Color(0xFF008069)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => Navigator.pop(context, null),
                    child: Text(isMr ? 'रद्द करा' : 'Cancel',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008069),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => Navigator.pop(context, _selected),
                    child: Text(isMr ? 'लागू करा' : 'Apply',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper to get a human-readable label for a timer value.
String disappearingTimerLabel(String value, {bool isMr = false}) {
  final opt = _kTimerOptions.firstWhere(
    (o) => o.value == value,
    orElse: () => _kTimerOptions.last,
  );
  return isMr ? opt.labelMr : opt.labelEn;
}

/// Compute expiresAt from now + duration string.
DateTime? expiresAtFromTimer(String timerValue) {
  final now = DateTime.now();
  switch (timerValue) {
    case '24h': return now.add(const Duration(hours: 24));
    case '7d': return now.add(const Duration(days: 7));
    case '90d': return now.add(const Duration(days: 90));
    default: return null;
  }
}
