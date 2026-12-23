import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/state/auth_notifier.dart';

class AccessibilitySettingsScreen extends StatefulWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  State<AccessibilitySettingsScreen> createState() => _AccessibilitySettingsScreenState();
}

class _AccessibilitySettingsScreenState extends State<AccessibilitySettingsScreen> {
  bool _highContrast = false;
  bool _boldText = false;
  bool _reduceAnimation = false;
  bool _talkBackOptimized = true;
  double _textScale = 1.0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      setState(() {
        _highContrast = sp.getBool('access_high_contrast') ?? false;
        _boldText = sp.getBool('access_bold_text') ?? false;
        _reduceAnimation = sp.getBool('access_reduce_animation') ?? false;
        _talkBackOptimized = sp.getBool('access_talkback') ?? true;
        _textScale = sp.getDouble('access_text_scale') ?? 1.0;
      });
    } catch (_) {}
  }

  Future<void> _saveBool(String key, bool val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(key, val);
  }

  Future<void> _saveDouble(String key, double val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setDouble(key, val);
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'सुलभता' : 'Accessibility', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'दृष्टी व सुवाच्यता' : 'Vision & Readability',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.contrast_rounded, color: Color(0xFF64748B)),
            title: Text(isMr ? 'हाय कॉन्ट्रास्ट मोड' : 'High Contrast Mode', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr
                  ? 'शेतशिवारात कडक उन्हात चॅट व पीक सल्ला स्पष्ट दिसण्यासाठी कॉन्ट्रास्ट वाढवा'
                  : 'Increase contrast for clear visibility in bright sunlight',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _highContrast,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _highContrast = val);
              _saveBool('access_high_contrast', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.format_bold_rounded, color: Color(0xFF64748B)),
            title: Text(isMr ? 'ठळक मजकूर' : 'Bold Text', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'वाचण्यास सोपे जाण्यासाठी सर्व फॉन्ट ठळक करा' : 'Make text bolder for easier reading',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _boldText,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _boldText = val);
              _saveBool('access_bold_text', val);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isMr ? 'मजकुराचा आकार' : 'Text Size', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    Text('${(_textScale * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008069))),
                  ],
                ),
                Slider(
                  value: _textScale,
                  min: 0.8,
                  max: 1.4,
                  divisions: 6,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    setState(() => _textScale = val);
                    _saveDouble('access_text_scale', val);
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Motion & Audio
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'हालचाल व सहाय्यक ऑडिओ' : 'Motion & Assistive Audio',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.motion_photos_off_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'ॲनिमेशन कमी करा' : 'Reduce animations', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr
                  ? 'बॅटरी बचत आणि वेगवान कामगिरीसाठी अनावश्यक हालचाली बंद करा'
                  : 'Turn off motion effects for faster performance and battery saving',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _reduceAnimation,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _reduceAnimation = val);
              _saveBool('access_reduce_animation', val);
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'टॉकबॅक आणि व्हॉइस मार्गदर्शन' : 'TalkBack & Voice Guidance', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr
                  ? 'स्क्रीनवरील माहिती बोलून दाखवण्यासाठी व्हॉईस सपोर्ट सक्रिय ठेवा'
                  : 'Enable voice feedback to read screen content aloud',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _talkBackOptimized,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _talkBackOptimized = val);
              _saveBool('access_talkback', val);
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
