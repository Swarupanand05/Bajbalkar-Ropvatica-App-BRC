import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/location_detection_service.dart';
import '../state/auth_notifier.dart';
import '../../home/screens/main_navigation_screen.dart';

class CropEntry {
  final String name;
  final String localName;
  double acres;

  CropEntry({
    required this.name,
    required this.localName,
    this.acres = 2.0,
  });
}

class ProfileSetupScreen extends StatefulWidget {
  final String phoneNumber;

  const ProfileSetupScreen({super.key, required this.phoneNumber});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _searchCropController = TextEditingController();
  
  // Multi-crop list (Rule 27: Customer can have multiple crops)
  final List<CropEntry> _selectedCrops = [];
  
  // Location state (Rule 29-33: Validation, Fresh GPS, Confirmation UI, Manual Fallback)
  DetectedLocation? _detectedLocation;
  String _selectedState = 'Maharashtra';
  String _selectedDistrict = '';
  String _selectedVillage = '';
  bool _isDetectingLocation = true;
  bool _isLocationConfirmed = false;
  bool _showManualLocation = false;

  File? _profileImage;
  bool _isSaving = false;

  // Master crop catalog (Rule 26 & 28)
  static const List<Map<String, String>> _masterCrops = [
    {'en': 'Soybean', 'mr': 'सोयाबीन', 'cat': 'CashCrop', 'icon': '🌱'},
    {'en': 'Sugarcane', 'mr': 'ऊस', 'cat': 'CashCrop', 'icon': '🎋'},
    {'en': 'Wheat', 'mr': 'गहू', 'cat': 'Cereal', 'icon': '🌾'},
    {'en': 'Cotton', 'mr': 'कापूस', 'cat': 'CashCrop', 'icon': '☁️'},
    {'en': 'Maize', 'mr': 'मका', 'cat': 'Cereal', 'icon': '🌽'},
    {'en': 'Groundnut', 'mr': 'भुईमूग', 'cat': 'CashCrop', 'icon': '🥜'},
    {'en': 'Chilli', 'mr': 'मिरची', 'cat': 'Vegetable', 'icon': '🌶️'},
    {'en': 'Tomato', 'mr': 'टोमॅटो', 'cat': 'Vegetable', 'icon': '🍅'},
    {'en': 'Onion', 'mr': 'कांदा', 'cat': 'Vegetable', 'icon': '🧅'},
    {'en': 'Potato', 'mr': 'बटाटा', 'cat': 'Vegetable', 'icon': '🥔'},
    {'en': 'Pomegranate', 'mr': 'डाळिंब', 'cat': 'Horticulture', 'icon': '🍎'},
    {'en': 'Chickpea', 'mr': 'हरभरा', 'cat': 'Pulse', 'icon': '🌱'},
    {'en': 'Grapes', 'mr': 'द्राक्षे', 'cat': 'Horticulture', 'icon': '🍇'},
  ];

  static const List<Map<String, dynamic>> _masterGeographies = [
    {
      'stateEn': 'Maharashtra',
      'stateMr': 'महाराष्ट्र',
      'districts': [
        {'en': 'Solapur', 'mr': 'सोलापूर', 'defaultVillage': 'Sangola'},
        {'en': 'Pune', 'mr': 'पुणे', 'defaultVillage': 'Junnar'},
        {'en': 'Nashik', 'mr': 'नाशिक', 'defaultVillage': 'Niphad'},
        {'en': 'Ahmednagar', 'mr': 'अहिल्यानगर', 'defaultVillage': 'Sangamner'},
        {'en': 'Satara', 'mr': 'सातारा', 'defaultVillage': 'Karad'},
        {'en': 'Kolhapur', 'mr': 'कोल्हापूर', 'defaultVillage': 'Shirol'},
        {'en': 'Sangli', 'mr': 'सांगली', 'defaultVillage': 'Miraj'},
        {'en': 'Chhatrapati Sambhajinagar', 'mr': 'छत्रपती संभाजीनगर', 'defaultVillage': 'Paithan'},
        {'en': 'Jalgaon', 'mr': 'जळगाव', 'defaultVillage': 'Raver'},
        {'en': 'Nagpur', 'mr': 'नागपूर', 'defaultVillage': 'Katol'},
      ]
    },
    {
      'stateEn': 'Karnataka',
      'stateMr': 'कर्नाटक',
      'districts': [
        {'en': 'Vijayapura', 'mr': 'विजापूर', 'defaultVillage': 'Indi'},
        {'en': 'Belagavi', 'mr': 'बेळगाव', 'defaultVillage': 'Chikkodi'},
        {'en': 'Bagalkot', 'mr': 'बागलकोट', 'defaultVillage': 'Jamkhandi'},
        {'en': 'Dharwad', 'mr': 'धारवाड', 'defaultVillage': 'Hubballi'},
      ]
    },
    {
      'stateEn': 'Gujarat',
      'stateMr': 'गुजरात',
      'districts': [
        {'en': 'Anand', 'mr': 'आणंद', 'defaultVillage': 'Anand'},
        {'en': 'Vadodara', 'mr': 'वडोदरा', 'defaultVillage': 'Padra'},
        {'en': 'Surat', 'mr': 'सुरत', 'defaultVillage': 'Kamrej'},
        {'en': 'Rajkot', 'mr': 'राजकोट', 'defaultVillage': 'Gondal'},
      ]
    },
    {
      'stateEn': 'Madhya Pradesh',
      'stateMr': 'मध्य प्रदेश',
      'districts': [
        {'en': 'Khargone', 'mr': 'खरगोन', 'defaultVillage': 'Barwaha'},
        {'en': 'Indore', 'mr': 'इंदूर', 'defaultVillage': 'Depalpur'},
        {'en': 'Ujjain', 'mr': 'उज्जैन', 'defaultVillage': 'Nagda'},
      ]
    },
    {
      'stateEn': 'Telangana',
      'stateMr': 'तेलंगणा',
      'districts': [
        {'en': 'Nizamabad', 'mr': 'निजामाबाद', 'defaultVillage': 'Armoor'},
        {'en': 'Warangal', 'mr': 'वारंगळ', 'defaultVillage': 'Narsampet'},
      ]
    },
    {
      'stateEn': 'Andhra Pradesh',
      'stateMr': 'आंध्र प्रदेश',
      'districts': [
        {'en': 'Ananthapuramu', 'mr': 'अनंतपूर', 'defaultVillage': 'Tadipatri'},
      ]
    },
    {
      'stateEn': 'Tamil Nadu',
      'stateMr': 'तमिळनाडू',
      'districts': [
        {'en': 'Coimbatore', 'mr': 'कोइम्बतूर', 'defaultVillage': 'Pollachi'},
      ]
    },
    {
      'stateEn': 'Rajasthan',
      'stateMr': 'राजस्थान',
      'districts': [
        {'en': 'Kota', 'mr': 'कोटा', 'defaultVillage': 'Ramganj Mandi'},
        {'en': 'Jaipur', 'mr': 'जयपूर', 'defaultVillage': 'Chomu'},
      ]
    },
    {
      'stateEn': 'Uttar Pradesh',
      'stateMr': 'उत्तर प्रदेश',
      'districts': [
        {'en': 'Varanasi', 'mr': 'वाराणसी', 'defaultVillage': 'Pindra'},
        {'en': 'Lucknow', 'mr': 'लखनौ', 'defaultVillage': 'Bakshi Ka Talab'},
      ]
    },
    {
      'stateEn': 'Punjab',
      'stateMr': 'पंजाब',
      'districts': [
        {'en': 'Ludhiana', 'mr': 'लुधियाना', 'defaultVillage': 'Jagraon'},
      ]
    },
    {
      'stateEn': 'Haryana',
      'stateMr': 'हरियाणा',
      'districts': [
        {'en': 'Karnal', 'mr': 'करनाल', 'defaultVillage': 'Gharaunda'},
      ]
    },
    {
      'stateEn': 'Delhi',
      'stateMr': 'दिल्ली',
      'districts': [
        {'en': 'North West Delhi', 'mr': 'वायव्य दिल्ली', 'defaultVillage': 'Alipur'},
      ]
    },
    {
      'stateEn': 'Goa',
      'stateMr': 'गोवा',
      'districts': [
        {'en': 'North Goa', 'mr': 'उत्तर गोवा', 'defaultVillage': 'Pernem'},
      ]
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final auth = context.read<AuthNotifier>();
    final existingName = auth.currentUser?.fullName ?? auth.storage.userName ?? '';
    if (existingName.isNotEmpty) {
      _nameController.text = existingName;
    }

    // Customer-controlled crops: do NOT auto-default Soybean or 2.5 acres (Section 7 & 8)
    final existingCrop = auth.storage.userCropName;
    if (existingCrop != null && existingCrop.isNotEmpty) {
      final masterMatch = _masterCrops.firstWhere(
        (c) => c['en'] == existingCrop || c['mr'] == existingCrop,
        orElse: () => {'en': existingCrop, 'mr': existingCrop},
      );
      _selectedCrops.add(CropEntry(
        name: masterMatch['en'] ?? existingCrop,
        localName: masterMatch['mr'] ?? existingCrop,
        acres: auth.storage.userAcres > 0 ? auth.storage.userAcres : 1.0,
      ));
    }

    await _detectFreshLocation();
  }

  Future<void> _detectFreshLocation() async {
    setState(() {
      _isDetectingLocation = true;
      _isLocationConfirmed = false;
    });

    try {
      final loc = await LocationDetectionService.instance.detectLocation(
        storage: context.read<AuthNotifier>().storage,
        forceFresh: true,
      );

      if (mounted) {
        setState(() {
          _detectedLocation = loc;
          _selectedDistrict = loc.district;
          _selectedVillage = loc.village;
          _isDetectingLocation = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isDetectingLocation = false;
          _showManualLocation = true;
        });
      }
    }
  }

  void _showCropSelectorDialog() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    _searchCropController.clear();
    List<Map<String, String>> filteredCrops = List.from(_masterCrops);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isMr ? 'पीक निवडा' : 'Select Crop',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Search box (Rule 26: Search crop...)
                  TextField(
                    controller: _searchCropController,
                    decoration: InputDecoration(
                      hintText: isMr ? 'पीक शोधा... (उदा. गहू, सोयाबीन)' : 'Search crop... (e.g. Wheat, Soybean)',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onChanged: (query) {
                      setModalState(() {
                        final q = query.trim().toLowerCase();
                        filteredCrops = _masterCrops.where((c) {
                          return c['en']!.toLowerCase().contains(q) || c['mr']!.toLowerCase().contains(q);
                        }).toList();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: filteredCrops.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFE2E8F0)),
                      itemBuilder: (context, index) {
                        final crop = filteredCrops[index];
                        final isAlreadyAdded = _selectedCrops.any((c) => c.name == crop['en']);
                        return ListTile(
                          leading: Text(crop['icon'] ?? '🌱', style: const TextStyle(fontSize: 24)),
                          title: Text(
                            isMr ? '${crop['mr']} (${crop['en']})' : '${crop['en']} (${crop['mr']})',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isAlreadyAdded ? Colors.grey : const Color(0xFF1E293B),
                            ),
                          ),
                          subtitle: Text(crop['cat'] ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          trailing: isAlreadyAdded
                              ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                              : const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                          onTap: () {
                            if (!isAlreadyAdded) {
                              setState(() {
                                _selectedCrops.add(CropEntry(
                                  name: crop['en']!,
                                  localName: crop['mr']!,
                                  acres: 2.0,
                                ));
                              });
                            }
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, maxWidth: 600, maxHeight: 600, imageQuality: 85);
      if (picked != null) {
        setState(() => _profileImage = File(picked.path));
      }
    } catch (_) {}
  }

  void _showImagePickerModal() {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isMr ? 'प्रोफाईल फोटो निवडा' : 'Select Profile Photo',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.camera);
                    },
                    child: Column(
                      children: [
                        const Icon(Icons.camera_alt_rounded, color: AppColors.primary, size: 36),
                        const SizedBox(height: 6),
                        Text(isMr ? 'कॅमेरा' : 'Camera'),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _pickImage(ImageSource.gallery);
                    },
                    child: Column(
                      children: [
                        const Icon(Icons.photo_library_rounded, color: AppColors.primary, size: 36),
                        const SizedBox(height: 6),
                        Text(isMr ? 'गॅलरी' : 'Gallery'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    final isMr = context.read<AuthNotifier>().currentLanguage == 'mr';
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isMr ? 'कृपया आपले पूर्ण नाव प्रविष्ट करा' : 'Please enter your full name'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    if (_selectedCrops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isMr ? 'कृपया किमान एक पीक निवडा' : 'Please select at least one crop'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final auth = context.read<AuthNotifier>();

    final totalAcres = _selectedCrops.fold<double>(0, (sum, item) => sum + item.acres);
    final cropNames = _selectedCrops.map((c) => c.name).toList();

    await auth.updateProfileInfo(
      name: name,
      district: _selectedDistrict,
      village: _selectedVillage,
      acres: totalAcres,
      cropName: cropNames.first,
      cropNames: cropNames,
      avatarPath: _profileImage?.path,
    );

    setState(() => _isSaving = false);

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMr = context.watch<AuthNotifier>().currentLanguage == 'mr';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          isMr ? 'शेतकरी व पीक प्रोफाइल' : 'Farmer & Crop Profile',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      onTap: _showImagePickerModal,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFE2E8F0),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
                        ),
                        child: ClipOval(
                          child: _profileImage != null
                              ? Image.file(_profileImage!, fit: BoxFit.cover)
                              : const Icon(Icons.person, size: 56, color: Color(0xFF94A3B8)),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 1. Farmer Name
              Text(
                isMr ? 'शेतकऱ्याचे नाव *' : 'Farmer Full Name *',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: isMr ? 'उदा. रमेश पाटील' : 'e.g. Ramesh Patil',
                  prefixIcon: const Icon(Icons.person_rounded, color: AppColors.primary),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 2. Multi-Crop Selection (Rule 26 & 27)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isMr ? 'माझी पिके *' : 'My Crops *',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
                  ),
                  Text(
                    '${_selectedCrops.length} ${isMr ? "पिके जोडली" : "crops added"}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // List of added crops
              if (_selectedCrops.isNotEmpty)
                Column(
                  children: _selectedCrops.asMap().entries.map((entry) {
                    final index = entry.key;
                    final crop = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.eco_rounded, color: AppColors.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isMr ? crop.localName : crop.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E293B)),
                                ),
                                Text(
                                  isMr ? '${crop.name} • ${crop.acres} एकर' : '${crop.localName} • ${crop.acres} Acres',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                          if (_selectedCrops.length > 1)
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.redAccent, size: 20),
                              tooltip: isMr ? 'काढून टाका' : 'Remove',
                              onPressed: () {
                                setState(() {
                                  _selectedCrops.removeAt(index);
                                });
                              },
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),

              // "+ Add Another Crop" & "Select Crop ▼" action bar
              OutlinedButton.icon(
                onPressed: _showCropSelectorDialog,
                icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                label: Text(
                  isMr ? 'पीक निवडा ▼ / आणखी पीक जोडा' : 'Select Crop ▼ (+ Add Another Crop)',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  minimumSize: const Size(double.infinity, 46),
                ),
              ),
              const SizedBox(height: 24),

              // 3. Location Detection & Confirmation (Rule 29, 31, 32, 33)
              Text(
                isMr ? 'स्थान निश्चितीकरण' : 'Location Confirmation',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 8),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isLocationConfirmed ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isLocationConfirmed ? const Color(0xFF22C55E) : const Color(0xFFE2E8F0),
                    width: _isLocationConfirmed ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isLocationConfirmed ? Icons.check_circle_rounded : Icons.my_location_rounded,
                          color: _isLocationConfirmed ? const Color(0xFF16A34A) : AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isMr ? '📍 शोधलेले स्थान' : '📍 Detected Location',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _isLocationConfirmed ? const Color(0xFF16A34A) : const Color(0xFF1E293B),
                          ),
                        ),
                        const Spacer(),
                        if (_detectedLocation != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              isMr ? 'अचूकता: ${_detectedLocation!.accuracyLabel}' : 'Accuracy: ${_detectedLocation!.accuracyLabelEn}',
                              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isDetectingLocation
                          ? (isMr ? 'GPS स्थान शोधत आहे...' : 'Detecting GPS location...')
                          : (_selectedVillage.isNotEmpty || _selectedDistrict.isNotEmpty
                              ? '$_selectedVillage, $_selectedDistrict, $_selectedState'
                              : (isMr ? 'स्थान निवडलेले नाही. कृपया स्वतः निवडा.' : 'Location not selected. Please choose manually.')),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 14),

                    // Confirmation Buttons (Rule 32)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isLocationConfirmed = true;
                                _showManualLocation = false;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              elevation: 0,
                            ),
                            child: Text(
                              isMr ? 'हे स्थान वापरा' : 'Use This Location',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _detectFreshLocation,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                          child: Text(
                            isMr ? 'पुन्हा शोधा' : 'Detect Again',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            setState(() => _showManualLocation = !_showManualLocation);
                          },
                          child: Text(
                            isMr ? 'स्वतः निवडा' : 'Choose Manually',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),

                    // Manual Fallback Dropdown across India
                    if (_showManualLocation) ...[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        value: _selectedState.isNotEmpty ? _selectedState : 'Maharashtra',
                        decoration: InputDecoration(
                          labelText: isMr ? 'राज्य निवडा' : 'Select State',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: _masterGeographies
                            .map((g) => DropdownMenuItem<String>(
                                  value: g['stateEn'] as String,
                                  child: Text(isMr ? (g['stateMr'] as String) : (g['stateEn'] as String)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final matchState = _masterGeographies.firstWhere((g) => g['stateEn'] == val);
                            final districts = matchState['districts'] as List<Map<String, String>>;
                            setState(() {
                              _selectedState = val;
                              _selectedDistrict = districts.first['en']!;
                              _selectedVillage = districts.first['defaultVillage'] ?? '';
                              _isLocationConfirmed = true;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: () {
                          final matchState = _masterGeographies.firstWhere(
                            (g) => g['stateEn'] == _selectedState,
                            orElse: () => _masterGeographies.first,
                          );
                          final districts = matchState['districts'] as List<Map<String, String>>;
                          return districts.any((d) => d['en'] == _selectedDistrict)
                              ? _selectedDistrict
                              : districts.first['en'];
                        }(),
                        decoration: InputDecoration(
                          labelText: isMr ? 'जिल्हा निवडा' : 'Select District',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: (() {
                          final matchState = _masterGeographies.firstWhere(
                            (g) => g['stateEn'] == _selectedState,
                            orElse: () => _masterGeographies.first,
                          );
                          final districts = matchState['districts'] as List<Map<String, String>>;
                          return districts.map((d) => DropdownMenuItem<String>(
                                value: d['en']!,
                                child: Text(isMr ? d['mr']! : d['en']!),
                              )).toList();
                        })(),
                        onChanged: (val) {
                          if (val != null) {
                            final matchState = _masterGeographies.firstWhere((g) => g['stateEn'] == _selectedState);
                            final districts = matchState['districts'] as List<Map<String, String>>;
                            final matchDist = districts.firstWhere((d) => d['en'] == val, orElse: () => districts.first);
                            setState(() {
                              _selectedDistrict = val;
                              _selectedVillage = matchDist['defaultVillage'] ?? '';
                              _isLocationConfirmed = true;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: _selectedVillage,
                        decoration: InputDecoration(
                          labelText: isMr ? 'गाव / तालुका' : 'Village / Taluka',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onChanged: (val) {
                          setState(() {
                            _selectedVillage = val.trim();
                            _isLocationConfirmed = true;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Save & Continue CTA
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 1,
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          isMr ? 'पूर्ण करा आणि पुढे जा' : 'Save & Continue',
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
