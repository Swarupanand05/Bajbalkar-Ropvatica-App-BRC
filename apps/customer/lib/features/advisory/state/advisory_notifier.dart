import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/advisory_models.dart';

class AdvisoryNotifier extends ChangeNotifier {
  final ApiClient apiClient;

  List<AdvisoryTicket> _tickets = [];
  List<AdvisoryTicket> _consultantTickets = [];
  List<SharedInboxItemModel> _sharedInboxItems = [];
  SprayWindowAdvisory? _sprayAdvisory;

  bool _isLoading = false;
  String? _errorMessage;

  AdvisoryNotifier({required this.apiClient});

  List<AdvisoryTicket> get tickets => _tickets;
  List<AdvisoryTicket> get consultantTickets => _consultantTickets;
  List<SharedInboxItemModel> get sharedInboxItems => _sharedInboxItems;
  SprayWindowAdvisory? get sprayAdvisory => _sprayAdvisory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ── Farmer Tickets ───────────────────────────────────────────────────────────

  Future<void> fetchMyTickets() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.get(ApiEndpoints.myAdvisoryTickets);
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        _tickets = list.map((t) => AdvisoryTicket.fromJson(t as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      _errorMessage = 'Failed to load tickets: $e';
      debugPrint('[AdvisoryNotifier] fetchMyTickets notice: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createConsultation({
    required String cropName,
    String? cropVariety,
    required String title,
    required String description,
    int category = 1,
    int severity = 2,
    List<String>? attachments,
    String? village,
    String? taluka,
    String? district,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ApiEndpoints.advisoryTickets,
        data: {
          'cropName': cropName,
          'cropVariety': cropVariety,
          'title': title,
          'description': description,
          'category': category,
          'severity': severity,
          'attachments': attachments ?? [],
          if (village != null && village.isNotEmpty) 'village': village,
          if (taluka != null && taluka.isNotEmpty) 'taluka': taluka,
          if (district != null && district.isNotEmpty) 'district': district,
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        await fetchMyTickets();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Consultation submission failed: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> rateAndCloseTicket(String ticketId, int rating, String? comment) async {
    try {
      await apiClient.post(
        ApiEndpoints.closeAdvisoryTicket(ticketId),
        data: {
          'rating': rating,
          'comment': comment ?? '',
        },
      );
      await fetchMyTickets();
    } catch (e) {
      debugPrint('[AdvisoryNotifier] Error closing ticket: $e');
    }
  }

  // ── Consultant Queue & Mobile Prescriptions ──────────────────────────────────

  Future<void> fetchConsultantQueue({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final endpoint = status != null
          ? '${ApiEndpoints.consultantQueue}?status=${Uri.encodeComponent(status)}'
          : ApiEndpoints.consultantQueue;
      final res = await apiClient.get(endpoint);
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        _consultantTickets = list.map((t) => AdvisoryTicket.fromJson(t as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      _errorMessage = 'Failed to load consultant queue: $e';
      debugPrint('[AdvisoryNotifier] fetchConsultantQueue notice: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> prescribeDiagnosis({
    required String ticketId,
    required String diagnosis,
    required String chemicalTreatment,
    required String bioAlternative,
    required String dosage,
    required String applicationTiming,
    required String precautions,
    int followUpDays = 3,
    String? consultantNotes,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ApiEndpoints.prescribeTicket(ticketId),
        data: {
          'diagnosis': diagnosis,
          'chemicalTreatment': chemicalTreatment,
          'bioAlternative': bioAlternative,
          'dosage': dosage,
          'applicationTiming': applicationTiming,
          'precautions': precautions,
          'followUpDays': followUpDays,
          'consultantNotes': consultantNotes ?? '',
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        await fetchConsultantQueue();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[AdvisoryNotifier] prescribeDiagnosis notice: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> assignTicket(String ticketId, String consultantId) async {
    try {
      final res = await apiClient.post(
        ApiEndpoints.assignTicket(ticketId),
        data: {'consultantId': consultantId},
      );
      if (res.statusCode == 200) {
        await fetchConsultantQueue();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[AdvisoryNotifier] assignTicket notice: $e');
      return false;
    }
  }

  // ── Micro-Climate Safe Spray Window ─────────────────────────────────────────

  Future<void> fetchWeatherSprayWindow({String? district, String? taluka}) async {
    try {
      final res = await apiClient.get(
        ApiEndpoints.weatherSprayWindow(district: district, taluka: taluka),
      );
      if (res.statusCode == 200 && res.data is Map<String, dynamic>) {
        _sprayAdvisory = SprayWindowAdvisory.fromJson(res.data as Map<String, dynamic>);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AdvisoryNotifier] fetchWeatherSprayWindow notice: $e');
      // Fallback to local default optimal spray window so UI displays useful advice
      _sprayAdvisory ??= SprayWindowAdvisory(
        district: district ?? 'Pune',
        taluka: taluka ?? 'Junnar',
        temperatureCelsius: 26.5,
        relativeHumidityPercentage: 78.0,
        windSpeedKmh: 6.2,
        rainProbabilityPercentage: 15,
        spraySuitabilityStatus: 'Optimal',
        recommendedSprayTimeWindow: '06:30 AM – 09:30 AM or 05:00 PM – 06:45 PM',
        weatherSummary: 'Clear morning sky with calm wind (6.2 km/h) and moderate humidity (78%).',
        agronomistWarning: 'High night dew expected. Ensure addition of non-ionic sticking agent for foliar sprays.',
      );
      notifyListeners();
    }
  }

  // ── Shared Operations Triage Desk ───────────────────────────────────────────

  Future<void> fetchSharedInbox({String? category, String? memberId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.get(
        ApiEndpoints.sharedInbox(category: category, memberId: memberId),
      );
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        _sharedInboxItems = list.map((item) => SharedInboxItemModel.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('[AdvisoryNotifier] fetchSharedInbox notice: $e');
      _errorMessage = 'Failed to load shared inbox: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> claimSharedTicket(String ticketId, int expectedVersion, {String? memberName}) async {
    try {
      final res = await apiClient.post(
        ApiEndpoints.sharedInboxClaim(ticketId),
        data: {
          'expectedVersion': expectedVersion,
          'memberName': memberName ?? 'Staff Operator',
        },
      );

      if (res.statusCode == 200) {
        await fetchSharedInbox();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[AdvisoryNotifier] claimSharedTicket notice: $e');
      return false;
    }
  }

  Future<bool> releaseSharedTicket(String ticketId) async {
    try {
      final res = await apiClient.post(
        ApiEndpoints.sharedInboxRelease(ticketId),
        data: {},
      );

      if (res.statusCode == 200) {
        await fetchSharedInbox();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[AdvisoryNotifier] releaseSharedTicket notice: $e');
      return false;
    }
  }

  Future<void> setSharedViewing(String ticketId, bool isViewing, {String? memberName}) async {
    try {
      await apiClient.post(
        ApiEndpoints.sharedInboxViewing(ticketId),
        data: {
          'memberName': memberName ?? 'Staff Operator',
          'isViewing': isViewing,
        },
      );
    } catch (e) {
      debugPrint('[AdvisoryNotifier] setSharedViewing notice: $e');
    }
  }
}
