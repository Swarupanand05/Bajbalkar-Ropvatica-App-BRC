import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_client.dart';
import '../../auth/state/auth_notifier.dart';
import '../../profile/state/farmer_notifier.dart';

class NearbyServicesScreen extends StatefulWidget {
  const NearbyServicesScreen({super.key});

  @override
  State<NearbyServicesScreen> createState() => _NearbyServicesScreenState();
}

class _NearbyServicesScreenState extends State<NearbyServicesScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _nearbyList = [];

  // Default coordinate center (can be GPS or manual district)
  final double _latitude = 18.5204; // e.g. Central Maharashtra
  final double _longitude = 73.8567;
  double _radiusKm = 25.0;

  // Manual fallback selection
  String? _selectedState = 'Maharashtra';
  String? _selectedDistrict;
  List<String> _states = [];
  List<String> _districts = [];
  bool _isManualMode = false;

  @override
  void initState() {
    super.initState();
    _initLocationAndFetch();
  }

  Future<void> _initLocationAndFetch() async {
    final auth = context.read<AuthNotifier>();
    final farmer = context.read<FarmerNotifier>();
    final prof = farmer.profile;

    // If user has district in profile, use it
    if (prof != null && prof.district.isNotEmpty) {
      _selectedDistrict = prof.district;
    } else if (auth.storage.userDistrict?.isNotEmpty == true) {
      _selectedDistrict = auth.storage.userDistrict;
    }

    await _fetchNearbyServices();
    _loadStates();
  }

  Future<void> _loadStates() async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get(ApiEndpoints.locationStates);
      if (res.statusCode == 200 && res.data is List) {
        setState(() {
          _states = List<String>.from(res.data);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadDistricts(String state) async {
    try {
      final api = context.read<ApiClient>();
      final res = await api.get(ApiEndpoints.locationDistricts(state));
      if (res.statusCode == 200 && res.data is List) {
        setState(() {
          _districts = (res.data as List).map<String>((d) {
            if (d is Map && (d.containsKey('name') || d.containsKey('Name'))) {
              return (d['name'] ?? d['Name']).toString();
            }
            return d.toString();
          }).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchNearbyServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final api = context.read<ApiClient>();
      final url = ApiEndpoints.nearbyFarmers(
        latitude: _latitude,
        longitude: _longitude,
        radiusKm: _radiusKm,
        limit: 30,
      );

      final res = await api.get(url);
      if (res.statusCode == 200 && res.data is List) {
        setState(() {
          _nearbyList = List<Map<String, dynamic>>.from(
            res.data.map((item) => Map<String, dynamic>.from(item as Map)),
          );
        });
      } else {
        setState(() {
          _nearbyList = [];
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'जवळपासचे सेवा/शेतकरी शोधण्यात अडचण आली: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final isMr = auth.currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isMr ? 'जवळपासच्या सेवा व शेतकरी' : 'Nearby Services & Farmers',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: Icon(_isManualMode ? Icons.my_location : Icons.tune),
            tooltip: isMr ? 'स्थान बदला' : 'Change Location / Filter',
            onPressed: () {
              setState(() => _isManualMode = !_isManualMode);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter / Location Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isMr
                            ? 'त्रिज्या: ${_radiusKm.toInt()} किमी अंतरातील सेवा'
                            : 'Within ${_radiusKm.toInt()} km radius',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                    Text(
                      '${_nearbyList.length} ${isMr ? "सापडले" : "found"}',
                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      isMr ? 'अंतर:' : 'Radius:',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    Expanded(
                      child: Slider(
                        value: _radiusKm,
                        min: 5,
                        max: 100,
                        divisions: 19,
                        activeColor: AppColors.primary,
                        label: '${_radiusKm.toInt()} km',
                        onChanged: (val) {
                          setState(() => _radiusKm = val);
                        },
                        onChangeEnd: (_) => _fetchNearbyServices(),
                      ),
                    ),
                  ],
                ),
                if (_isManualMode) ...[
                  const Divider(height: 16),
                  Text(
                    isMr ? 'राज्य व जिल्हा मॅन्युअल निवडा (GPS बंद असल्यास):' : 'Select State & District manually:',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedState,
                          isExpanded: true,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            labelText: isMr ? 'राज्य' : 'State',
                          ),
                          items: _states.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedState = val;
                                _selectedDistrict = null;
                              });
                              _loadDistricts(val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedDistrict,
                          isExpanded: true,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            labelText: isMr ? 'जिल्हा' : 'District',
                          ),
                          items: _districts.map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedDistrict = val);
                              _fetchNearbyServices();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Privacy Notice Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFE8F5E9),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, size: 16, color: Color(0xFF008069)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isMr
                        ? 'गोपनीयता संरक्षण: अचूक GPS न दाखवता सुरक्षित अंदाजे अंतर दाखवले जाते.'
                        : 'Privacy Protected: Locations are anonymized to grid-level distance.',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF008069)),
                  ),
                ),
              ],
            ),
          ),

          // Content List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                              const SizedBox(height: 12),
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _fetchNearbyServices,
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                                child: Text(isMr ? 'पुन्हा प्रयत्न करा' : 'Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _nearbyList.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.nature_people_outlined, size: 56, color: Color(0xFF94A3B8)),
                                  const SizedBox(height: 12),
                                  Text(
                                    isMr
                                        ? '${_radiusKm.toInt()} किमी परिसरात कोणतीही नोंद आढळली नाही.'
                                        : 'No services or farmers found within ${_radiusKm.toInt()} km.',
                                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 15),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isMr ? 'त्रिज्या वाढवून पुन्हा पहा.' : 'Try expanding the search radius slider.',
                                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: _nearbyList.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                              final item = _nearbyList[idx];
                              final distanceKm = (item['distanceKm'] as num?)?.toDouble() ?? 0.0;
                              final locationStr = item['location']?.toString() ??
                                  [item['village'], item['taluka'], item['district']].where((s) => s != null && s.isNotEmpty).join(', ');
                              final crops = (item['crops'] as List?)?.map((c) => c.toString()).toList() ?? [];

                              return Card(
                                elevation: 1.5,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                                            child: const Icon(Icons.agriculture, color: AppColors.primary),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item['displayName']?.toString() ?? (isMr ? 'शेतकरी / कृषी केंद्र' : 'Farmer / Agri Service'),
                                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                                ),
                                                if (locationStr.isNotEmpty)
                                                  Text(
                                                    locationStr,
                                                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE2E8F0),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '${distanceKm.toStringAsFixed(1)} km',
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (crops.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: crops.map((c) => Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: const Color(0xFFE2E8F0)),
                                            ),
                                            child: Text(
                                              c,
                                              style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                                            ),
                                          )).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
