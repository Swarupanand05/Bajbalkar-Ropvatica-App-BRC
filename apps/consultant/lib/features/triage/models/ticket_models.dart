// Advisory ticket models for the Consultant App
class AdvisoryTicket {
  final String id;
  final String ticketNumber;
  final String farmerId;
  final String farmerName;
  final String farmerPhone;
  final String cropName;
  final String title;
  final String description;
  final String status; // Open | Assigned | InProgress | Resolved | Closed
  final String? assignedConsultantId;
  final String? assignedConsultantName;
  final String? imageUrl;
  final String village;
  final String district;
  final Prescription? prescription;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const AdvisoryTicket({
    required this.id,
    required this.ticketNumber,
    required this.farmerId,
    required this.farmerName,
    required this.farmerPhone,
    required this.cropName,
    required this.title,
    required this.description,
    required this.status,
    this.assignedConsultantId,
    this.assignedConsultantName,
    this.imageUrl,
    required this.village,
    required this.district,
    this.prescription,
    required this.createdAt,
    this.updatedAt,
  });

  factory AdvisoryTicket.fromJson(Map<String, dynamic> json) => AdvisoryTicket(
        id: json['id'] ?? '',
        ticketNumber: json['ticketNumber'] ?? '',
        farmerId: json['farmerId'] ?? '',
        farmerName: json['farmerName'] ?? 'Unknown Farmer',
        farmerPhone: json['farmerPhone'] ?? '',
        cropName: json['cropName'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        status: json['status']?.toString() ?? 'Open',
        assignedConsultantId: json['assignedConsultantId'],
        assignedConsultantName: json['assignedConsultantName'],
        imageUrl: json['imageUrl'],
        village: json['village'] ?? '',
        district: json['district'] ?? '',
        prescription: json['prescription'] != null
            ? Prescription.fromJson(json['prescription'])
            : null,
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
        updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt']) : null,
      );

  bool get isOpen       => status == 'Open';
  bool get isAssigned   => status == 'Assigned';
  bool get isInProgress => status == 'InProgress';
  bool get isResolved   => status == 'Resolved';
  bool get isClosed     => status == 'Closed';
}

class Prescription {
  final String id;
  final String diagnosedIssue;
  final String severity;
  final String chemicalTreatment;
  final String bioTreatment;
  final String dosageInstructions;
  final String applicationMethod;
  final int followUpDays;
  final String notes;

  const Prescription({
    required this.id,
    required this.diagnosedIssue,
    required this.severity,
    required this.chemicalTreatment,
    required this.bioTreatment,
    required this.dosageInstructions,
    required this.applicationMethod,
    required this.followUpDays,
    required this.notes,
  });

  factory Prescription.fromJson(Map<String, dynamic> json) => Prescription(
        id: json['id'] ?? '',
        diagnosedIssue: json['diagnosedIssue'] ?? '',
        severity: json['severity'] ?? 'Moderate',
        chemicalTreatment: json['chemicalTreatment'] ?? '',
        bioTreatment: json['bioTreatment'] ?? '',
        dosageInstructions: json['dosageInstructions'] ?? '',
        applicationMethod: json['applicationMethod'] ?? '',
        followUpDays: json['followUpDays'] ?? 7,
        notes: json['notes'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        'diagnosis': diagnosedIssue,
        'diagnosedIssue': diagnosedIssue,
        'severity': severity,
        'chemicalTreatment': chemicalTreatment,
        'bioAlternative': bioTreatment,
        'bioTreatment': bioTreatment,
        'dosage': dosageInstructions,
        'dosageInstructions': dosageInstructions,
        'applicationTiming': applicationMethod,
        'applicationMethod': applicationMethod,
        'followUpDays': followUpDays,
        'consultantNotes': notes,
        'notes': notes,
      };
}
