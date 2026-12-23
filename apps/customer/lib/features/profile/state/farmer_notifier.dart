import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/farmer_models.dart';

class FarmerNotifier extends ChangeNotifier {
  final ApiClient apiClient;

  FarmerProfileData? _profile;
  List<FarmerProfileData> _searchResults = [];
  bool _isLoading = false;
  bool _isSearching = false;

  FarmerNotifier({required this.apiClient});

  FarmerProfileData? get profile => _profile;
  List<FarmerProfileData> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  bool get isSearching => _isSearching;

  /// Reactive crops list — derived from the loaded profile. No extra fetch needed.
  List<CropHolding> get crops => _profile?.crops ?? const [];

  /// Display name for the farmer (village + taluka used as fallback identifier).
  String get displayName {
    if (_profile == null) return '';
    final loc = [_profile!.village, _profile!.taluka].where((s) => s.isNotEmpty).join(', ');
    return loc.isNotEmpty ? loc : _profile!.customerId;
  }

  Future<void> fetchProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await apiClient.get(ApiEndpoints.farmerMe);
      if (res.statusCode == 200 && res.data != null) {
        _profile = FarmerProfileData.fromJson(res.data as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[FarmerNotifier] Error loading farmer profile: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchFarmers({
    String? crop,
    String? village,
    String? district,
    String? segment,
    int skip = 0,
    int take = 20,
  }) async {
    _isSearching = true;
    notifyListeners();

    try {
      final url = ApiEndpoints.farmerSearch(
        crop: crop,
        village: village,
        district: district,
        segment: segment,
        skip: skip,
        take: take,
      );
      final res = await apiClient.get(url);
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        _searchResults = list.map((item) => FarmerProfileData.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      debugPrint('[FarmerNotifier] Error searching farmers: $e');
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<bool> saveProfile({
    required double totalLandAcres,
    required String irrigationType,
    required String soilType,
    required String village,
    required String taluka,
    required String district,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ApiEndpoints.farmerProfile,
        data: {
          'totalLandAcres': totalLandAcres,
          'irrigationType': irrigationType,
          'soilType': soilType,
          'village': village,
          'taluka': taluka,
          'district': district,
          'tags': [],
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        _profile = FarmerProfileData.fromJson(res.data as Map<String, dynamic>);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[FarmerNotifier] Error saving profile: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCrop({
    required String name,
    required String variety,
    required double areaAcres,
    required String currentStage,
  }) async {
    try {
      await apiClient.post(
        ApiEndpoints.farmerCrops,
        data: {
          'name': name,
          'variety': variety,
          'areaAcres': areaAcres,
          'currentStage': currentStage,
        },
      );
      await fetchProfile();
    } catch (e) {
      debugPrint('[FarmerNotifier] Error adding crop: $e');
    }
  }

  Future<void> updateCropStage(String cropId, String newStage) async {
    try {
      await apiClient.put(
        ApiEndpoints.farmerCropById(cropId),
        data: {'currentStage': newStage},
      );
      await fetchProfile();
    } catch (e) {
      debugPrint('[FarmerNotifier] Error updating stage: $e');
    }
  }

  /// Delete a crop holding. Optimistically removes from local list, then calls API.
  Future<void> deleteCrop(String cropId) async {
    if (_profile != null) {
      // Optimistic removal
      final updated = _profile!.crops.where((c) => c.id != cropId).toList();
      _profile = FarmerProfileData(
        customerId: _profile!.customerId,
        name: _profile!.name,
        nameMr: _profile!.nameMr,
        phoneNumber: _profile!.phoneNumber,
        totalLandAcres: _profile!.totalLandAcres,
        irrigationType: _profile!.irrigationType,
        soilType: _profile!.soilType,
        village: _profile!.village,
        taluka: _profile!.taluka,
        district: _profile!.district,
        segment: _profile!.segment,
        crops: updated,
      );
      notifyListeners();
    }
    try {
      await apiClient.delete(ApiEndpoints.farmerCropById(cropId));
    } catch (e) {
      debugPrint('[FarmerNotifier] Error deleting crop: $e');
      await fetchProfile(); // Revert on failure
    }
  }
}
