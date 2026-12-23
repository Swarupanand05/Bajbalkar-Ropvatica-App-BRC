import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/state/auth_notifier.dart';

class StorageDataSettingsScreen extends StatefulWidget {
  const StorageDataSettingsScreen({super.key});

  @override
  State<StorageDataSettingsScreen> createState() => _StorageDataSettingsScreenState();
}

class _StorageDataSettingsScreenState extends State<StorageDataSettingsScreen> {
  bool _useLessDataForCalls = false;
  String _mediaUploadQualityEn = 'Auto';
  String _mediaUploadQualityMr = 'स्वयंचलित';

  List<String> _mobileDataAutoDownload = ['Photos'];
  List<String> _wifiAutoDownload = ['Photos', 'Audio', 'Videos', 'Documents'];
  List<String> _roamingAutoDownload = [];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      setState(() {
        _useLessDataForCalls = sp.getBool('storage_less_data_calls') ?? false;
        _mediaUploadQualityEn = sp.getString('storage_upload_quality') ?? 'Auto';
        if (_mediaUploadQualityEn == 'Auto') _mediaUploadQualityMr = 'स्वयंचलित';
        if (_mediaUploadQualityEn == 'Best quality') _mediaUploadQualityMr = 'सर्वोत्तम गुणवत्ता';
        if (_mediaUploadQualityEn == 'Data saver') _mediaUploadQualityMr = 'डेटा बचत';

        _mobileDataAutoDownload = sp.getStringList('storage_mobile_autodownload') ?? ['Photos'];
        _wifiAutoDownload = sp.getStringList('storage_wifi_autodownload') ?? ['Photos', 'Audio', 'Videos', 'Documents'];
        _roamingAutoDownload = sp.getStringList('storage_roaming_autodownload') ?? [];
      });
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('storage_less_data_calls', _useLessDataForCalls);
    await sp.setString('storage_upload_quality', _mediaUploadQualityEn);
    await sp.setStringList('storage_mobile_autodownload', _mobileDataAutoDownload);
    await sp.setStringList('storage_wifi_autodownload', _wifiAutoDownload);
    await sp.setStringList('storage_roaming_autodownload', _roamingAutoDownload);
  }

  void _showAutoDownloadDialog({
    required String title,
    required List<String> currentSelected,
    required bool isMr,
    required ValueChanged<List<String>> onSave,
  }) {
    final mediaMap = isMr
        ? {'Photos': 'फोटो', 'Audio': 'ऑडिओ', 'Videos': 'व्हिडिओ', 'Documents': 'दस्तऐवज'}
        : {'Photos': 'Photos', 'Audio': 'Audio', 'Videos': 'Videos', 'Documents': 'Documents'};

    final allMediaKeys = ['Photos', 'Audio', 'Videos', 'Documents'];
    final tempSelected = List<String>.from(currentSelected);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: allMediaKeys
                .map(
                  (key) => CheckboxListTile(
                    title: Text(mediaMap[key] ?? key, style: const TextStyle(fontSize: 14)),
                    value: tempSelected.contains(key),
                    activeColor: const Color(0xFF008069),
                    onChanged: (val) {
                      setDialogState(() {
                        if (val == true) {
                          tempSelected.add(key);
                        } else {
                          tempSelected.remove(key);
                        }
                      });
                    },
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isMr ? 'रद्द करा' : 'Cancel', style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069)),
              onPressed: () {
                onSave(tempSelected);
                _savePrefs();
                Navigator.pop(ctx);
              },
              child: Text(isMr ? 'ठीक आहे' : 'OK', style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showQualityDialog(bool isMr) {
    final options = isMr
        ? [
            {'title': 'स्वयंचलित', 'val': 'स्वयंचलित'},
            {'title': 'सर्वोत्तम गुणवत्ता', 'val': 'सर्वोत्तम गुणवत्ता'},
            {'title': 'डेटा बचत', 'val': 'डेटा बचत'},
          ]
        : [
            {'title': 'Auto', 'val': 'Auto'},
            {'title': 'Best quality', 'val': 'Best quality'},
            {'title': 'Data saver', 'val': 'Data saver'},
          ];

    final currentVal = isMr ? _mediaUploadQualityMr : _mediaUploadQualityEn;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isMr ? 'मीडिया अपलोड गुणवत्ता' : 'Media upload quality', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (q) => RadioListTile<String>(
                  title: Text(q['title']!, style: const TextStyle(fontSize: 14)),
                  value: q['val']!,
                  groupValue: currentVal,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        if (isMr) {
                          _mediaUploadQualityMr = val;
                          if (val == 'स्वयंचलित') _mediaUploadQualityEn = 'Auto';
                          if (val == 'सर्वोत्तम गुणवत्ता') _mediaUploadQualityEn = 'Best quality';
                          if (val == 'डेटा बचत') _mediaUploadQualityEn = 'Data saver';
                        } else {
                          _mediaUploadQualityEn = val;
                          if (val == 'Auto') _mediaUploadQualityMr = 'स्वयंचलित';
                          if (val == 'Best quality') _mediaUploadQualityMr = 'सर्वोत्तम गुणवत्ता';
                          if (val == 'Data saver') _mediaUploadQualityMr = 'डेटा बचत';
                        }
                      });
                      _savePrefs();
                      Navigator.pop(ctx);
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  String _formatMediaSummary(List<String> list, bool isMr) {
    if (list.isEmpty) return isMr ? 'काहीही नाही' : 'No media';
    final mediaMap = isMr
        ? {'Photos': 'फोटो', 'Audio': 'ऑडिओ', 'Videos': 'व्हिडिओ', 'Documents': 'दस्तऐवज'}
        : {'Photos': 'Photos', 'Audio': 'Audio', 'Videos': 'Videos', 'Documents': 'Documents'};
    return list.map((k) => mediaMap[k] ?? k).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'स्टोरेज आणि डेटा' : 'Storage and data', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Manage storage
          ListTile(
            leading: const Icon(Icons.folder_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'स्टोरेज व्यवस्थापित करा' : 'Manage storage', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(isMr ? '४२.८ MB वापरले • १८.२ GB शिल्लक' : '42.8 MB used • 18.2 GB free', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'स्टोरेज विश्लेषण: पिकांचे फोटो (२८ MB), व्हॉईस नोट्स (१४.८ MB)' : 'Storage analysis: Crop Photos (28 MB), Voice Notes (14.8 MB)')),
              );
            },
          ),
          const Divider(height: 1, indent: 56),

          // Network usage
          ListTile(
            leading: const Icon(Icons.data_usage_rounded, color: Color(0xFF64748B)),
            title: Text(isMr ? 'नेटवर्क वापर' : 'Network usage', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(isMr ? '१२८ MB पाठवले • ३४२ MB प्राप्त' : '128 MB sent • 342 MB received', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isMr ? 'नेटवर्क: संदेश (१२ MB), कॉल (११८ MB), मीडिया (२१२ MB)' : 'Network: Messages (12 MB), Calls (118 MB), Media (212 MB)')),
              );
            },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.phone_in_talk_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'कॉलसाठी कमी डेटा वापरा' : 'Use less data for calls', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'मंद नेटवर्कवर ऑडिओ आणि व्हिडिओ कॉल अधिक कार्यक्षम करते' : 'Optimizes audio and video calls on slow 2G/3G farm networks',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            value: _useLessDataForCalls,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _useLessDataForCalls = val);
              _savePrefs();
            },
          ),
          const Divider(height: 1),

          // Media Auto-Download
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'मीडिया आपोआप डाउनलोड' : 'Media auto-download',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'मोबाइल डेटा वापरताना' : 'When using mobile data', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_formatMediaSummary(_mobileDataAutoDownload, isMr),
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showAutoDownloadDialog(
              title: isMr ? 'मोबाइल डेटा वापरताना' : 'When using mobile data',
              currentSelected: _mobileDataAutoDownload,
              isMr: isMr,
              onSave: (l) => setState(() => _mobileDataAutoDownload = l),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'वाय-फाय कनेक्ट असताना' : 'When connected on Wi-Fi', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_formatMediaSummary(_wifiAutoDownload, isMr),
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showAutoDownloadDialog(
              title: isMr ? 'वाय-फाय कनेक्ट असताना' : 'When connected on Wi-Fi',
              currentSelected: _wifiAutoDownload,
              isMr: isMr,
              onSave: (l) => setState(() => _wifiAutoDownload = l),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'रोमिंगवर असताना' : 'When roaming', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_formatMediaSummary(_roamingAutoDownload, isMr),
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: () => _showAutoDownloadDialog(
              title: isMr ? 'रोमिंगवर असताना' : 'When roaming',
              currentSelected: _roamingAutoDownload,
              isMr: isMr,
              onSave: (l) => setState(() => _roamingAutoDownload = l),
            ),
          ),
          const Divider(height: 1),

          // Media Quality
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              isMr ? 'मीडिया गुणवत्ता' : 'Media upload quality',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            title: Text(isMr ? 'मीडिया अपलोड गुणवत्ता' : 'Media upload quality', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(isMr ? _mediaUploadQualityMr : _mediaUploadQualityEn, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: () => _showQualityDialog(isMr),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
