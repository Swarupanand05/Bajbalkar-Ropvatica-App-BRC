class AdvisoryPrescription {
  final String diagnosis;
  final String chemicalTreatment;
  final String bioAlternative;
  final String dosage;
  final String applicationTiming;
  final String precautions;
  final int followUpDays;
  final DateTime prescribedAt;

  AdvisoryPrescription({
    required this.diagnosis,
    required this.chemicalTreatment,
    required this.bioAlternative,
    required this.dosage,
    required this.applicationTiming,
    required this.precautions,
    this.followUpDays = 3,
    required this.prescribedAt,
  });

  factory AdvisoryPrescription.fromJson(Map<String, dynamic> json) {
    return AdvisoryPrescription(
      diagnosis: json['diagnosis']?.toString() ?? '',
      chemicalTreatment: json['chemicalTreatment']?.toString() ?? '',
      bioAlternative: json['bioAlternative']?.toString() ?? '',
      dosage: json['dosage']?.toString() ?? '',
      applicationTiming: json['applicationTiming']?.toString() ?? '',
      precautions: json['precautions']?.toString() ?? '',
      followUpDays: json['followUpDays'] is int ? json['followUpDays'] : 3,
      prescribedAt: json['prescribedAt'] != null
          ? DateTime.tryParse(json['prescribedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'diagnosis': diagnosis,
        'chemicalTreatment': chemicalTreatment,
        'bioAlternative': bioAlternative,
        'dosage': dosage,
        'applicationTiming': applicationTiming,
        'precautions': precautions,
        'followUpDays': followUpDays,
        'prescribedAt': prescribedAt.toIso8601String(),
      };
}

class AdvisoryTicket {
  final String id;
  final String ticketNumber;
  final String cropName;
  final String? cropVariety;
  final String title;
  final String description;
  final String status; // Open | Assigned | InProgress | Resolved | Closed
  final String? farmerName;
  final String? farmerPhone;
  final String? customerId;
  final String? severity;
  final String? suggestedDiagnosis;
  final List<String> attachments;
  final AdvisoryPrescription? prescription;
  final DateTime createdAt;

  AdvisoryTicket({
    required this.id,
    required this.ticketNumber,
    required this.cropName,
    this.cropVariety,
    required this.title,
    required this.description,
    required this.status,
    this.farmerName,
    this.farmerPhone,
    this.customerId,
    this.severity,
    this.suggestedDiagnosis,
    this.attachments = const [],
    this.prescription,
    required this.createdAt,
  });

  factory AdvisoryTicket.fromJson(Map<String, dynamic> json) {
    return AdvisoryTicket(
      id: json['id']?.toString() ?? '',
      ticketNumber: json['ticketNumber']?.toString() ?? '',
      cropName: json['cropName']?.toString() ?? '',
      cropVariety: json['cropVariety']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Open',
      farmerName: json['farmerName']?.toString(),
      farmerPhone: json['farmerPhone']?.toString(),
      customerId: json['customerId']?.toString() ?? json['farmerCustomerId']?.toString(),
      severity: json['severity']?.toString() ?? 'Moderate',
      suggestedDiagnosis: json['suggestedDiagnosis']?.toString() ?? json['aiDiagnosis']?.toString(),
      attachments: json['attachments'] is List
          ? (json['attachments'] as List).map((e) => e.toString()).toList()
          : const [],
      prescription: json['prescription'] != null
          ? AdvisoryPrescription.fromJson(json['prescription'] as Map<String, dynamic>)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class SprayWindowAdvisory {
  final String district;
  final String taluka;
  final double temperatureCelsius;
  final double relativeHumidityPercentage;
  final double windSpeedKmh;
  final int rainProbabilityPercentage;
  final String spraySuitabilityStatus; // Optimal | Caution | Unfavorable
  final String recommendedSprayTimeWindow;
  final String weatherSummary;
  final String agronomistWarning;

  SprayWindowAdvisory({
    required this.district,
    required this.taluka,
    required this.temperatureCelsius,
    required this.relativeHumidityPercentage,
    required this.windSpeedKmh,
    required this.rainProbabilityPercentage,
    required this.spraySuitabilityStatus,
    required this.recommendedSprayTimeWindow,
    required this.weatherSummary,
    required this.agronomistWarning,
  });

  factory SprayWindowAdvisory.fromJson(Map<String, dynamic> json) {
    return SprayWindowAdvisory(
      district: json['district']?.toString() ?? 'Pune',
      taluka: json['taluka']?.toString() ?? 'Junnar',
      temperatureCelsius: (json['temperatureCelsius'] as num?)?.toDouble() ?? 26.5,
      relativeHumidityPercentage: (json['relativeHumidityPercentage'] as num?)?.toDouble() ?? 78.0,
      windSpeedKmh: (json['windSpeedKmh'] as num?)?.toDouble() ?? 6.2,
      rainProbabilityPercentage: (json['rainProbabilityPercentage'] as num?)?.toInt() ?? 15,
      spraySuitabilityStatus: json['spraySuitabilityStatus']?.toString() ?? 'Optimal',
      recommendedSprayTimeWindow: json['recommendedSprayTimeWindow']?.toString() ??
          '06:30 AM – 09:30 AM or 05:00 PM – 06:45 PM',
      weatherSummary: json['weatherSummary']?.toString() ??
          'Clear morning sky with calm wind and moderate humidity.',
      agronomistWarning: json['agronomistWarning']?.toString() ??
          'High night dew expected. Ensure addition of sticking agent for foliar sprays.',
    );
  }

  bool get isOptimal => spraySuitabilityStatus.toLowerCase() == 'optimal';
  bool get isCaution => spraySuitabilityStatus.toLowerCase() == 'caution';
}

class SharedInboxItemModel {
  final String id;
  final String ticketId;
  final String ticketNumber;
  final String farmerCustomerId;
  final String farmerName;
  final String farmerPhone;
  final String cropName;
  final String title;
  final String category;
  final String severity;
  final String status;
  final int ticketVersion;
  final String? claimedByMemberId;
  final String? claimedByMemberName;
  final DateTime? claimedAt;
  final List<String> activeViewingMemberNames;
  final bool isSlaBreached;

  SharedInboxItemModel({
    required this.id,
    required this.ticketId,
    required this.ticketNumber,
    required this.farmerCustomerId,
    required this.farmerName,
    required this.farmerPhone,
    required this.cropName,
    required this.title,
    required this.category,
    required this.severity,
    required this.status,
    required this.ticketVersion,
    this.claimedByMemberId,
    this.claimedByMemberName,
    this.claimedAt,
    this.activeViewingMemberNames = const [],
    this.isSlaBreached = false,
  });

  factory SharedInboxItemModel.fromJson(Map<String, dynamic> json) {
    return SharedInboxItemModel(
      id: json['id']?.toString() ?? '',
      ticketId: json['ticketId']?.toString() ?? '',
      ticketNumber: json['ticketNumber']?.toString() ?? '',
      farmerCustomerId: json['farmerCustomerId']?.toString() ?? '',
      farmerName: json['farmerName']?.toString() ?? 'Farmer',
      farmerPhone: json['farmerPhone']?.toString() ?? '',
      cropName: json['cropName']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      severity: json['severity']?.toString() ?? 'Medium',
      status: json['status']?.toString() ?? 'Open',
      ticketVersion: (json['ticketVersion'] as num?)?.toInt() ?? 1,
      claimedByMemberId: json['claimedByMemberId']?.toString(),
      claimedByMemberName: json['claimedByMemberName']?.toString(),
      claimedAt: json['claimedAt'] != null ? DateTime.tryParse(json['claimedAt'].toString()) : null,
      activeViewingMemberNames: json['activeViewingMemberNames'] is List
          ? (json['activeViewingMemberNames'] as List).map((e) => e.toString()).toList()
          : const [],
      isSlaBreached: json['isSlaBreached'] == true,
    );
  }

  bool get isClaimed => claimedByMemberId != null && claimedByMemberId!.isNotEmpty;
  bool get isViewing => activeViewingMemberNames.isNotEmpty;
}
