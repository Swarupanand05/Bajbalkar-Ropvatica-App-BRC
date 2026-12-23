import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../auth/state/auth_notifier.dart';

/// WhatsApp Linked Devices Management Screen for Primary Phone
class LinkedDevicesScreen extends StatefulWidget {
  const LinkedDevicesScreen({super.key});

  @override
  State<LinkedDevicesScreen> createState() => _LinkedDevicesScreenState();
}

class _LinkedDevicesScreenState extends State<LinkedDevicesScreen> {
  List<Map<String, dynamic>> _linkedDevices = [];

  @override
  void initState() {
    super.initState();
    _loadPersistedDevices();
  }

  IconData _getIconForType(String? type) {
    if (type == 'tablet') return Icons.tablet_android_rounded;
    if (type == 'mobile') return Icons.phone_android_rounded;
    return Icons.laptop_windows_rounded;
  }

  Future<void> _loadPersistedDevices() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final jsonStr = sp.getString('linked_devices_list_v2');
      if (jsonStr != null) {
        final List decoded = jsonDecode(jsonStr);
        setState(() {
          _linkedDevices = decoded.map((e) {
            final m = Map<String, dynamic>.from(e);
            m['icon'] = _getIconForType(m['type']?.toString());
            return m;
          }).toList();
        });
        return;
      }
    } catch (_) {}

    // Default initial devices on first install
    setState(() {
      _linkedDevices = [
        {
          'id': 'dev_1',
          'name': 'Google Chrome (Windows)',
          'location': 'Solapur, Maharashtra',
          'lastActive': 'Active now',
          'type': 'laptop',
          'icon': Icons.laptop_windows_rounded,
          'isCurrent': false,
        },
        {
          'id': 'dev_2',
          'name': 'Samsung Galaxy Tab S9',
          'location': 'Sangola, Maharashtra',
          'lastActive': 'Today at 03:15 PM',
          'type': 'tablet',
          'icon': Icons.tablet_android_rounded,
          'isCurrent': false,
        },
      ];
    });
    _savePersistedDevices();
  }

  Future<void> _savePersistedDevices() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final serializable = _linkedDevices.map((d) {
        return {
          'id': d['id'],
          'name': d['name'],
          'location': d['location'],
          'lastActive': d['lastActive'],
          'type': d['type'] ?? 'laptop',
          'isCurrent': d['isCurrent'] ?? false,
        };
      }).toList();
      await sp.setString('linked_devices_list_v2', jsonEncode(serializable));
    } catch (_) {}
  }

  void _openQrScannerViewfinder() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _QrScannerViewfinder(
          onCodeScanned: (code) {
            setState(() {
              _linkedDevices.insert(0, {
                'id': 'dev_${DateTime.now().millisecondsSinceEpoch}',
                'name': isMr ? 'नवीन जोडलेले डिव्हाइस' : 'New Companion Device',
                'location': 'Maharashtra, India',
                'lastActive': isMr ? 'आत्ताच' : 'Just now',
                'type': 'laptop',
                'icon': Icons.devices_other_rounded,
                'isCurrent': false,
              });
            });
            _savePersistedDevices();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(isMr ? 'नवीन डिव्हाइस यशस्वीरीत्या जोडले गेले!' : 'New companion device linked!'),
                backgroundColor: const Color(0xFF008069),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showDeviceOptions(Map<String, dynamic> device) {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(device['icon'] as IconData, size: 28, color: const Color(0xFF008069)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${device['location']} • ${device['lastActive']}',
                          style: const TextStyle(color: Colors.black54, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                title: Text(
                  isMr ? 'डिव्हाइसवरून बाहेर पडा' : 'Log out',
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  setState(() {
                    _linkedDevices.removeWhere((d) => d['id'] == device['id']);
                  });
                  _savePersistedDevices();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isMr ? '${device['name']} यशस्वीरीत्या लॉग आउट केले' : '${device['name']} logged out successfully')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF008069),
        title: Text(isMr ? 'जोडलेली उपकरणे' : 'Linked devices', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Illustration & Link Button Banner
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Multi-device Graphic
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF25D366).withValues(alpha: 0.3), width: 2),
                    ),
                    child: const Icon(Icons.devices_rounded, size: 60, color: Color(0xFF008069)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isMr ? 'वेब, डेस्कटॉप व टॅब्लेटवर ॲप वापरा' : 'Use BRC App on Web, Desktop & Tablets',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMr
                        ? 'आपले वैयक्तिक मेसेज आणि कॉल्स सर्व जोडलेल्या उपकरणांवर एंड-टू-एंड एन्क्रिप्टेड राहतात.'
                        : 'Your personal messages and calls are end-to-end encrypted across all linked devices.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                  ),
                  const SizedBox(height: 20),

                  // Big Green "Link a device" Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _openQrScannerViewfinder,
                      icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                      label: Text(
                        isMr ? 'डिव्हाइस जोडा' : 'Link a device',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF008069),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Device Status Section Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Text(
                    isMr ? 'सक्रिय उपकरणे' : 'DEVICE STATUS',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
                  ),
                ],
              ),
            ),

            // Linked Devices List
            if (_linkedDevices.isEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Center(
                  child: Text(
                    isMr
                        ? 'कोणतेही सक्रिय डिव्हाइस जोडलेले नाही.\nQR कोड स्कॅन करण्यासाठी "डिव्हाइस जोडा" दाबा.'
                        : 'No active companion devices connected.\nTap "Link a device" to scan a QR code.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _linkedDevices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final d = _linkedDevices[idx];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFE8F5E9),
                        child: Icon(d['icon'] as IconData, color: const Color(0xFF008069)),
                      ),
                      title: Text(
                        d['name'],
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      subtitle: Text(
                        '${d['location']} • ${d['lastActive']}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                      onTap: () => _showDeviceOptions(d),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

/// WhatsApp QR Scanner Viewfinder with Animated Laser Line
class _QrScannerViewfinder extends StatefulWidget {
  final Function(String code) onCodeScanned;
  const _QrScannerViewfinder({required this.onCodeScanned});

  @override
  State<_QrScannerViewfinder> createState() => _QrScannerViewfinderState();
}

class _QrScannerViewfinderState extends State<_QrScannerViewfinder>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  bool _isTorchOn = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _simulateCapture() {
    widget.onCodeScanned('brc_companion_auth_ok');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(isMr ? 'QR कोड स्कॅन करा' : 'Scan QR code', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded, color: Colors.white),
            onPressed: () => setState(() => _isTorchOn = !_isTorchOn),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Background simulation (dark camera feed)
          Container(
            color: const Color(0xFF0F172A),
          ),

          // Central QR Viewfinder Box
          GestureDetector(
            onTap: _simulateCapture,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF25D366), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Animated Scanning Laser Bar
                  AnimatedBuilder(
                    animation: _animCtrl,
                    builder: (context, child) {
                      return Positioned(
                        top: _animCtrl.value * 230,
                        left: 10,
                        right: 10,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: const Color(0xFF25D366),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF25D366).withValues(alpha: 0.8),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Instructional Text below Viewfinder
          Positioned(
            bottom: 60,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Text(
                  isMr
                      ? 'दुसऱ्या उपकरणावरील किंवा वेबवरील QR कोडवर कॅमेरा धरा'
                      : 'Point your camera at the QR code on your second device or web browser',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _simulateCapture,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: Text(isMr ? 'स्कॅन अनुकरण करा' : 'Simulate Successful Scan', style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
