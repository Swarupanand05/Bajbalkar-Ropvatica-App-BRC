import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/state/auth_notifier.dart';
import '../state/farmer_notifier.dart';

class AddCropDialog extends StatefulWidget {
  const AddCropDialog({super.key});

  @override
  State<AddCropDialog> createState() => _AddCropDialogState();
}

class _AddCropDialogState extends State<AddCropDialog> {
  static const List<Map<String, String>> _cropCatalog = [
    {'en': 'Soybean', 'mr': 'सोयाबीन'},
    {'en': 'Sugarcane', 'mr': 'ऊस'},
    {'en': 'Wheat', 'mr': 'गहू'},
    {'en': 'Cotton', 'mr': 'कापूस'},
    {'en': 'Maize', 'mr': 'मका'},
    {'en': 'Groundnut', 'mr': 'भुईमूग'},
    {'en': 'Chilli', 'mr': 'मिरची'},
    {'en': 'Tomato', 'mr': 'टोमॅटो'},
    {'en': 'Onion', 'mr': 'कांदा'},
    {'en': 'Potato', 'mr': 'बटाटा'},
    {'en': 'Pomegranate', 'mr': 'डाळिंब'},
    {'en': 'Chickpea', 'mr': 'हरभरा'},
  ];

  String? _selectedCropName;
  final _varietyCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  String _selectedUnit = 'Acre'; // Acre | Hectare | Guntha
  String _selectedStage = 'vegetative';

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return AlertDialog(
      title: Text(isMr ? 'शेतात नवीन पीक जोडा (+ Add Crop)' : 'Add Crop to Portfolio'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedCropName,
              decoration: InputDecoration(
                labelText: isMr ? 'पीक निवडा ▼' : 'Select Crop ▼',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items: _cropCatalog.map((c) => DropdownMenuItem(
                value: c['en']!,
                child: Text(isMr ? c['mr']! : c['en']!),
              )).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCropName = val);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _varietyCtrl,
              decoration: InputDecoration(
                labelText: isMr ? 'वाण / जात' : 'Variety',
                hintText: isMr ? 'उदा. अभिनव, फुले संगम' : 'e.g. Abhinav, Phule Sangam',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _acresCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: isMr ? 'क्षेत्र (प्रमाण)' : 'Land Area',
                      hintText: isMr ? 'उदा. १.५' : 'e.g. 1.5',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedUnit,
                    decoration: InputDecoration(
                      labelText: isMr ? 'एकक' : 'Unit',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    items: [
                      DropdownMenuItem(value: 'Acre', child: Text(isMr ? 'एकर' : 'Acre')),
                      DropdownMenuItem(value: 'Guntha', child: Text(isMr ? 'गुंठा' : 'Guntha')),
                      DropdownMenuItem(value: 'Hectare', child: Text(isMr ? 'हेक्टर' : 'Hectare')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedUnit = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedStage,
              decoration: InputDecoration(
                labelText: isMr ? 'वाढीची सध्याची अवस्था' : 'Current Growth Stage',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items: [
                DropdownMenuItem(value: 'sowing', child: Text(isMr ? 'लागवड किंवा रोपवाटिका' : 'Sowing or Nursery')),
                DropdownMenuItem(value: 'vegetative', child: Text(isMr ? 'शाकीय वाढ अवस्था' : 'Vegetative Growth')),
                DropdownMenuItem(value: 'flowering', child: Text(isMr ? 'फुलोरा अवस्था' : 'Flowering Stage')),
                DropdownMenuItem(value: 'fruit_setting', child: Text(isMr ? 'फळधारणा अवस्था' : 'Fruit Setting')),
                DropdownMenuItem(value: 'harvest', child: Text(isMr ? 'काढणी अवस्था' : 'Harvesting')),
              ],
              onChanged: (val) => setState(() => _selectedStage = val ?? 'vegetative'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(isMr ? 'रद्द करा' : 'Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = _selectedCropName;
            if (name == null || name.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'कृपया प्रथम पीक निवडा' : 'Please select a crop first')),
              );
              return;
            }

            final variety = _varietyCtrl.text.trim();
            final rawArea = double.tryParse(_acresCtrl.text.trim()) ?? 1.0;

            // Canonical conversion to Acres: 1 Hectare = 2.471 Acres; 1 Guntha = 0.025 Acres (40 Gunthas = 1 Acre)
            double canonicalAcres = rawArea;
            if (_selectedUnit == 'Hectare') {
              canonicalAcres = rawArea * 2.471;
            } else if (_selectedUnit == 'Guntha') {
              canonicalAcres = rawArea / 40.0;
            }

            context.read<FarmerNotifier>().addCrop(
                  name: name,
                  variety: variety,
                  areaAcres: double.parse(canonicalAcres.toStringAsFixed(2)),
                  currentStage: _selectedStage,
                );
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text(
            isMr ? 'पीक जोडा' : 'Add Crop',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
