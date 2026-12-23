class CropHolding {
  final String id;
  final String name;
  final String variety;
  final double areaAcres;
  final String currentStage; // vegetative | flowering | fruit_setting | harvest

  CropHolding({
    required this.id,
    required this.name,
    required this.variety,
    required this.areaAcres,
    required this.currentStage,
  });

  factory CropHolding.fromJson(Map<String, dynamic> json) {
    return CropHolding(
      id: json['cropId']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Crop',
      variety: json['variety']?.toString() ?? '',
      areaAcres: (json['areaAcres'] as num?)?.toDouble() ?? 1.0,
      currentStage: json['currentStage']?.toString() ?? 'vegetative',
    );
  }
}

class FarmerProfileData {
  final String customerId;
  final String name;
  final String nameMr;
  final String phoneNumber;
  final double totalLandAcres;
  final String irrigationType;
  final String soilType;
  final String village;
  final String taluka;
  final String district;
  final String segment;
  final List<CropHolding> crops;

  FarmerProfileData({
    required this.customerId,
    this.name = 'Farmer',
    this.nameMr = 'शेतकरी',
    this.phoneNumber = '',
    required this.totalLandAcres,
    required this.irrigationType,
    required this.soilType,
    required this.village,
    required this.taluka,
    required this.district,
    required this.segment,
    this.crops = const [],
  });

  factory FarmerProfileData.fromJson(Map<String, dynamic> json) {
    final cropsList = (json['crops'] as List?) ?? [];
    return FarmerProfileData(
      customerId: json['customerId']?.toString() ?? 'ROP-00001',
      name: json['name']?.toString() ?? json['fullName']?.toString() ?? 'Farmer',
      nameMr: json['nameMr']?.toString() ?? json['name']?.toString() ?? 'शेतकरी',
      phoneNumber: json['phoneNumber']?.toString() ?? json['phone']?.toString() ?? '',
      totalLandAcres: (json['totalLandAcres'] as num?)?.toDouble() ?? 2.0,
      irrigationType: json['irrigationType']?.toString() ?? 'Drip',
      soilType: json['soilType']?.toString() ?? 'Black',
      village: json['village']?.toString() ?? '',
      taluka: json['taluka']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      segment: json['segment']?.toString() ?? 'Smallholder',
      crops: cropsList.map((c) => CropHolding.fromJson(c as Map<String, dynamic>)).toList(),
    );
  }
}
