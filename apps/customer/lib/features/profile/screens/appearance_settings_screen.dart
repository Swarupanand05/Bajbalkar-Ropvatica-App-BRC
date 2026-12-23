import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/state/auth_notifier.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  State<AppearanceSettingsScreen> createState() => _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {
  String _themeMode = 'System default';
  String _wallpaper = 'Default Green Doodle';
  String _fontSize = 'Medium';
  bool _darkThemeWallpaperDimming = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final sp = await SharedPreferences.getInstance();
      setState(() {
        _themeMode = sp.getString('app_theme_mode') ?? 'System default';
        _wallpaper = sp.getString('app_wallpaper') ?? 'Default Green Doodle';
        _fontSize = sp.getString('app_font_size') ?? 'Medium';
        _darkThemeWallpaperDimming = sp.getBool('app_wallpaper_dimming') ?? true;
      });
    } catch (_) {}
  }

  Future<void> _saveTheme(String val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('app_theme_mode', val);
  }

  Future<void> _saveWallpaper(String val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('app_wallpaper', val);
  }

  Future<void> _saveFontSize(String val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('app_font_size', val);
  }

  Future<void> _saveDimming(bool val) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('app_wallpaper_dimming', val);
  }

  List<Map<String, dynamic>> _getWallpapers(bool isMr) => [
    {'name': isMr ? 'डीफॉल्ट हिरवे डूडल' : 'Default Green Doodle', 'color': const Color(0xFFE5DDD5), 'icon': Icons.grain_rounded},
    {'name': isMr ? 'मरगद हिरवा' : 'Emerald Green', 'color': const Color(0xFF075E54), 'icon': Icons.eco_rounded},
    {'name': isMr ? 'गडद रात्र' : 'Dark Forest', 'color': const Color(0xFF121B22), 'icon': Icons.dark_mode_rounded},
    {'name': isMr ? 'शेत माती' : 'Farm Earth', 'color': const Color(0xFFD7CCC8), 'icon': Icons.landscape_rounded},
    {'name': isMr ? 'सोनेरी सूर्यप्रकाश' : 'Amber Sun', 'color': const Color(0xFFFFF8E1), 'icon': Icons.wb_sunny_rounded},
  ];

  void _showThemeDialog() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final options = isMr
        ? ['सिस्टम डीफॉल्ट', 'लाईट मोड', 'डार्क मोड']
        : ['System default', 'Light', 'Dark'];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isMr ? 'थीम' : 'Theme', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (mode) => RadioListTile<String>(
                  title: Text(mode, style: const TextStyle(fontSize: 15)),
                  value: mode,
                  groupValue: _themeMode,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _themeMode = val);
                      _saveTheme(val);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isMr ? 'थीम बदलली: $val' : 'Theme set to: $val'),
                          backgroundColor: const Color(0xFF008069),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _showFontSizeDialog() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final options = isMr
        ? ['लहान', 'मध्यम', 'मोठा']
        : ['Small', 'Medium', 'Large'];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isMr ? 'फॉन्ट आकार' : 'Font size', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (size) => RadioListTile<String>(
                  title: Text(size, style: const TextStyle(fontSize: 15)),
                  value: size,
                  groupValue: _fontSize,
                  activeColor: const Color(0xFF008069),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _fontSize = val);
                      _saveFontSize(val);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isMr ? 'फॉन्ट आकार बदलला: $val' : 'Font size set to: $val'),
                          backgroundColor: const Color(0xFF008069),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  void _showWallpaperPicker() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final wallpapers = _getWallpapers(isMr);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMr ? 'चॅट वॉलपेपर निवडा' : 'Set Chat Wallpaper',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: wallpapers.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final wp = wallpapers[index];
                  final isSelected = wp['name'] == _wallpaper;
                  return InkWell(
                    onTap: () {
                      setState(() => _wallpaper = wp['name']);
                      _saveWallpaper(wp['name'] as String);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isMr ? 'वॉलपेपर अद्ययावत: ${wp['name']}' : 'Wallpaper updated: ${wp['name']}'),
                          backgroundColor: const Color(0xFF008069),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 80,
                      decoration: BoxDecoration(
                        color: wp['color'] as Color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF008069) : Colors.grey.shade300,
                          width: isSelected ? 3 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(wp['icon'] as IconData, color: isSelected ? const Color(0xFF008069) : Colors.black54, size: 28),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              (wp['name'] as String).split(' ')[0],
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isMr ? 'देखावा' : 'Appearance', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF008069),
        elevation: 0,
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              isMr ? 'प्रदर्शन' : 'Display',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'थीम' : 'Theme', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_themeMode, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: _showThemeDialog,
          ),
          ListTile(
            leading: const Icon(Icons.format_size_rounded, color: Color(0xFF64748B)),
            title: Text(isMr ? 'फॉन्ट आकार' : 'Font size', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_fontSize, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            onTap: _showFontSizeDialog,
          ),
          const Divider(height: 1, indent: 56),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              isMr ? 'चॅट वॉलपेपर' : 'Chat wallpaper',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.wallpaper_rounded, color: Color(0xFF64748B)),
            title: Text(isMr ? 'वॉलपेपर' : 'Wallpaper', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(_wallpaper, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            onTap: _showWallpaperPicker,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined, color: Color(0xFF64748B)),
            title: Text(isMr ? 'डार्क मोडमध्ये वॉलपेपर मंद करा' : 'Wallpaper dimming in dark mode', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            value: _darkThemeWallpaperDimming,
            activeThumbColor: const Color(0xFF008069),
            onChanged: (val) {
              setState(() => _darkThemeWallpaperDimming = val);
              _saveDimming(val);
            },
          ),
          const Divider(height: 1, indent: 56),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              isMr ? 'ॲप आयकॉन व ब्रँडिंग' : 'App Icon & Branding',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF008069)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.eco_rounded, color: Color(0xFF008069)),
            title: Text(isMr ? 'ब्रँड थीम' : 'Brand Theme', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            subtitle: Text(
              isMr ? 'बजबळकर रोपवाटिका अधिकृत हिरवी थीम' : 'Bajbalkar Nursery Official Green Theme',
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }
}
