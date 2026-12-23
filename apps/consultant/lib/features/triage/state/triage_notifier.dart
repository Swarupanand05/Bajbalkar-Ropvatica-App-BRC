import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../models/ticket_models.dart';

enum TriageFilter { all, open, assigned, inProgress, resolved }

class TriageNotifier extends ChangeNotifier {
  final ConsultantApiClient apiClient;

  TriageNotifier({required this.apiClient});

  List<AdvisoryTicket> _tickets = [];
  bool _isLoading = false;
  String? _error;
  TriageFilter _filter = TriageFilter.all;

  List<AdvisoryTicket> get tickets => _filteredTickets;
  bool get isLoading => _isLoading;
  String? get error => _error;
  TriageFilter get filter => _filter;

  List<AdvisoryTicket> get _filteredTickets {
    switch (_filter) {
      case TriageFilter.open:
        return _tickets.where((t) => t.isOpen).toList();
      case TriageFilter.assigned:
        return _tickets.where((t) => t.isAssigned).toList();
      case TriageFilter.inProgress:
        return _tickets.where((t) => t.isInProgress).toList();
      case TriageFilter.resolved:
        return _tickets.where((t) => t.isResolved || t.isClosed).toList();
      case TriageFilter.all:
        return _tickets;
    }
  }

  int get openCount       => _tickets.where((t) => t.isOpen).length;
  int get assignedCount   => _tickets.where((t) => t.isAssigned).length;
  int get inProgressCount => _tickets.where((t) => t.isInProgress).length;
  int get resolvedCount   => _tickets.where((t) => t.isResolved || t.isClosed).length;

  void setFilter(TriageFilter f) {
    _filter = f;
    notifyListeners();
  }

  // ── Fetch shared inbox ────────────────────────────────────────────
  Future<void> fetchSharedInbox() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await apiClient.get(ConsultantApiEndpoints.sharedInboxTickets);
      if (response.statusCode == 200) {
        final data = response.data as List<dynamic>;
        _tickets = data.map((j) => AdvisoryTicket.fromJson(j)).toList();
      }
    } catch (e) {
      _error = 'Could not load tickets: $e';
      _tickets = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  // ── Assign to self ────────────────────────────────────────────────
  Future<bool> assignToSelf(String ticketId) async {
    try {
      final response = await apiClient.patch(
        ConsultantApiEndpoints.assignTicket(ticketId),
      );
      if (response.statusCode == 200) {
        await fetchSharedInbox();
        return true;
      }
    } catch (_) {}
    return false;
  }

  // ── Submit prescription ───────────────────────────────────────────
  Future<bool> submitPrescription(String ticketId, Prescription prescription) async {
    try {
      final response = await apiClient.post(
        ConsultantApiEndpoints.addPrescription(ticketId),
        data: prescription.toJson(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await fetchSharedInbox();
        return true;
      }
    } catch (_) {}
    return false;
  }
}
