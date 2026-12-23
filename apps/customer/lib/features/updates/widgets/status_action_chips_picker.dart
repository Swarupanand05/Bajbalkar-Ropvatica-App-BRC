import 'package:flutter/material.dart';
import '../models/status_models.dart';

/// Bottom sheet for attaching Agricultural Action Chips to a status post.
/// Each chip drives a real farm transaction (dial, maps, chat deep-link).
class StatusActionChipsPicker extends StatefulWidget {
  final List<StatusActionChip> initialChips;
  final bool isMr;

  const StatusActionChipsPicker({
    super.key,
    this.initialChips = const [],
    this.isMr = false,
  });

  static Future<List<StatusActionChip>?> show(
    BuildContext context, {
    List<StatusActionChip> initialChips = const [],
    bool isMr = false,
  }) {
    return showModalBottomSheet<List<StatusActionChip>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatusActionChipsPicker(
        initialChips: initialChips,
        isMr: isMr,
      ),
    );
  }

  @override
  State<StatusActionChipsPicker> createState() => _StatusActionChipsPickerState();
}

class _StatusActionChipsPickerState extends State<StatusActionChipsPicker> {
  late Set<StatusActionChipType> _selectedTypes;

  @override
  void initState() {
    super.initState();
    _selectedTypes = widget.initialChips.map((c) => c.type).toSet();
  }

  static const List<_ChipOption> _options = [
    _ChipOption(
      type: StatusActionChipType.graftingInquiry,
      emoji: '🌱',
      colorLight: Color(0xFF1B4D2E),
      colorAccent: Color(0xFF4CAF50),
    ),
    _ChipOption(
      type: StatusActionChipType.callAgronomist,
      emoji: '📞',
      colorLight: Color(0xFF1A3A52),
      colorAccent: Color(0xFF29B6F6),
    ),
    _ChipOption(
      type: StatusActionChipType.nurseryDirections,
      emoji: '📍',
      colorLight: Color(0xFF4A1F1F),
      colorAccent: Color(0xFFEF5350),
    ),
    _ChipOption(
      type: StatusActionChipType.requestAdvisory,
      emoji: '🌿',
      colorLight: Color(0xFF1E3D2A),
      colorAccent: Color(0xFF66BB6A),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isMr = widget.isMr;
    final mq = MediaQuery.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(0, 0, 0, mq.viewInsets.bottom),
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
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                const Text('🎯', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Text(
                  isMr ? 'शेती क्रिया जोडा' : 'Add farm action chips',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              isMr
                  ? 'स्टेटसवर थेट क्रिया बटणे जोडा — दर्शक एकाच टचने चौकशी, कॉल किंवा दिशा मिळवू शकतात.'
                  : 'Add action buttons to your status — viewers can inquire, call or get directions in one tap.',
              style: const TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
            ),
          ),
          const SizedBox(height: 16),

          // Chip cards grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.85,
            children: _options.map((opt) {
              final isSelected = _selectedTypes.contains(opt.type);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedTypes.remove(opt.type);
                    } else {
                      _selectedTypes.add(opt.type);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected ? opt.colorLight : const Color(0xFF1F2C34),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? opt.colorAccent : Colors.white12,
                      width: isSelected ? 1.5 : 1,
                    ),
                    boxShadow: isSelected ? [BoxShadow(color: opt.colorAccent.withOpacity(0.25), blurRadius: 8)] : [],
                  ),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(opt.emoji, style: const TextStyle(fontSize: 26)),
                            const SizedBox(height: 6),
                            Text(
                              opt.type.label(isMr: isMr),
                              style: TextStyle(
                                color: isSelected ? opt.colorAccent : Colors.white70,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        Positioned(
                          top: 8, right: 8,
                          child: Container(
                            width: 20, height: 20,
                            decoration: BoxDecoration(color: opt.colorAccent, shape: BoxShape.circle),
                            child: const Icon(Icons.check, color: Colors.white, size: 14),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Done button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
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
                  final chips = _selectedTypes
                      .map((t) => StatusActionChip(type: t))
                      .toList();
                  Navigator.pop(context, chips);
                },
                child: Text(
                  _selectedTypes.isEmpty
                      ? (isMr ? 'चिप नाही (वगळा)' : 'No chips (skip)')
                      : '${isMr ? "जोडा" : "Add"} ${_selectedTypes.length} ${isMr ? "क्रिया" : "action${_selectedTypes.length > 1 ? "s" : ""}"}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipOption {
  final StatusActionChipType type;
  final String emoji;
  final Color colorLight;
  final Color colorAccent;
  const _ChipOption({required this.type, required this.emoji, required this.colorLight, required this.colorAccent});
}
