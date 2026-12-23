import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'local_storage.dart';

enum LocationAccuracyRating {
  excellent, // <= 15m
  good,      // <= 50m
  acceptable,// <= 150m
  poor,      // > 150m
  unknown,
}

class DetectedLocation {
  final double latitude;
  final double longitude;
  final double accuracy; // meters
  final LocationAccuracyRating accuracyRating;
  final DateTime timestamp;
  final String country;
  final String state;
  final String district;
  final String taluka;
  final String village;
  final String source;
  final bool isAutoDetected;
  final bool isStale;

  DetectedLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy = 25.0,
    this.accuracyRating = LocationAccuracyRating.good,
    DateTime? timestamp,
    this.country = 'India',
    this.state = 'Maharashtra',
    required this.district,
    this.taluka = '',
    required this.village,
    this.source = 'GPS',
    required this.isAutoDetected,
    this.isStale = false,
  }) : timestamp = timestamp ?? DateTime.now();

  String get displayName => '$village, $district';
  
  String get accuracyLabel {
    switch (accuracyRating) {
      case LocationAccuracyRating.excellent:
        return 'उत्कृष्ट';
      case LocationAccuracyRating.good:
        return 'चांगले';
      case LocationAccuracyRating.acceptable:
        return 'स्वीकार्य';
      case LocationAccuracyRating.poor:
        return 'कमी अचूकता';
      case LocationAccuracyRating.unknown:
        return 'अज्ञात';
    }
  }

  String get accuracyLabelEn {
    switch (accuracyRating) {
      case LocationAccuracyRating.excellent:
        return 'Excellent (<15m)';
      case LocationAccuracyRating.good:
        return 'Good (<50m)';
      case LocationAccuracyRating.acceptable:
        return 'Acceptable (<150m)';
      case LocationAccuracyRating.poor:
        return 'Poor (>150m)';
      case LocationAccuracyRating.unknown:
        return 'Unknown';
    }
  }
}

/// Service that acquires fresh high-accuracy GPS coordinates, classifies accuracy,
/// detects stale locations, and maps coordinates to Maharashtra agricultural regions.
class LocationDetectionService {
  static final LocationDetectionService instance = LocationDetectionService._();
  LocationDetectionService._();

  static LocationAccuracyRating evaluateAccuracy(double meters) {
    if (meters <= 0) return LocationAccuracyRating.unknown;
    if (meters <= 15) return LocationAccuracyRating.excellent;
    if (meters <= 50) return LocationAccuracyRating.good;
    if (meters <= 150) return LocationAccuracyRating.acceptable;
    return LocationAccuracyRating.poor;
  }

  /// Attempts to detect a fresh, current location using device GPS.
  /// Prioritizes currentPosition over stale lastKnownPosition (Rule 30).
  Future<DetectedLocation> detectLocation({
    LocalStorage? storage,
    bool forceFresh = true,
  }) async {
    // 1. If not forcing fresh, check if cached location exists
    if (!forceFresh &&
        storage != null &&
        storage.userDistrict != null &&
        storage.userDistrict!.isNotEmpty &&
        storage.userVillage != null &&
        storage.userVillage!.isNotEmpty &&
        storage.userLatitude != null &&
        storage.userLongitude != null) {
      return DetectedLocation(
        latitude: storage.userLatitude!,
        longitude: storage.userLongitude!,
        accuracy: 30.0,
        accuracyRating: LocationAccuracyRating.good,
        district: storage.userDistrict!,
        village: storage.userVillage!,
        isAutoDetected: true,
        isStale: true,
      );
    }

    // 2. Query device GPS hardware
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return fallbackLocation(storage: storage, isStale: true);
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          return fallbackLocation(storage: storage, isStale: true);
        }
      }

      Position? position;
      bool isStale = false;

      // Always prefer fresh high-accuracy position first (Rule 30)
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 6),
          ),
        );
      } catch (e) {
        debugPrint('[LocationDetectionService] Fresh position acquisition timed out, checking cached fallback: $e');
      }

      // If fresh failed, fall back to last known, but mark as stale
      if (position == null) {
        position = await Geolocator.getLastKnownPosition();
        isStale = true;
      }

      if (position == null) {
        return fallbackLocation(storage: storage, isStale: true);
      }

      final accuracyRating = evaluateAccuracy(position.accuracy);
      final detected = mapCoordinatesToRegion(
        position.latitude,
        position.longitude,
        accuracy: position.accuracy,
        rating: accuracyRating,
        timestamp: position.timestamp,
        isStale: isStale,
      );

      // Persist if storage provided
      if (storage != null) {
        await storage.setUserLatitude(position.latitude);
        await storage.setUserLongitude(position.longitude);
        await storage.setUserDistrict(detected.district);
        await storage.setUserVillage(detected.village);
      }

      return detected;
    } catch (e) {
      debugPrint('[LocationDetectionService] GPS resolution error: $e');
      return fallbackLocation(storage: storage, isStale: true);
    }
  }

  /// Backward-compatible alias for existing callers
  Future<DetectedLocation> autoDetectLocation({LocalStorage? storage}) {
    return detectLocation(storage: storage, forceFresh: false);
  }

  DetectedLocation fallbackLocation({LocalStorage? storage, bool isStale = false}) {
    final hasSaved = storage?.userDistrict?.isNotEmpty == true;
    final district = hasSaved ? storage!.userDistrict! : '';
    final village = storage?.userVillage?.isNotEmpty == true ? storage!.userVillage! : '';
    final lat = storage?.userLatitude ?? 0.0;
    final lng = storage?.userLongitude ?? 0.0;

    return DetectedLocation(
      latitude: lat,
      longitude: lng,
      accuracy: hasSaved ? 100.0 : 0.0,
      accuracyRating: hasSaved ? LocationAccuracyRating.acceptable : LocationAccuracyRating.unknown,
      country: 'India',
      state: '',
      district: district,
      village: village,
      source: hasSaved ? 'SavedProfile' : 'None',
      isAutoDetected: false,
      isStale: isStale,
    );
  }

  /// Maps GPS latitude & longitude coordinates to regional agricultural districts
  DetectedLocation mapCoordinatesToRegion(
    double lat,
    double lng, {
    double accuracy = 20.0,
    LocationAccuracyRating rating = LocationAccuracyRating.good,
    DateTime? timestamp,
    bool isStale = false,
  }) {
    String state = 'India';
    String district = '';
    String taluka = '';
    String village = '';

    // 1. Solapur & Sangola / Pandharpur region (Headquarters of Bajbalkar Ropvatika)
    if (lat >= 17.0 && lat <= 18.2 && lng >= 74.8 && lng <= 76.5) {
      state = 'Maharashtra';
      district = 'Solapur';
      if (lat >= 17.3 && lat <= 17.6 && lng >= 75.0 && lng <= 75.4) {
        taluka = 'Sangola';
        village = 'Sangola';
      } else {
        taluka = 'Pandharpur';
        village = 'Pandharpur';
      }
    } else if (lat >= 19.6 && lat <= 20.6 && lng >= 73.4 && lng <= 74.8) {
      state = 'Maharashtra';
      district = 'Nashik';
      taluka = 'Niphad';
      village = 'Niphad';
    } else if (lat >= 18.7 && lat <= 19.8 && lng >= 74.4 && lng <= 75.6) {
      state = 'Maharashtra';
      district = 'Ahmednagar';
      taluka = 'Sangamner';
      village = 'Sangamner';
    } else if (lat >= 17.2 && lat <= 18.2 && lng >= 73.6 && lng <= 74.6) {
      state = 'Maharashtra';
      district = 'Satara';
      taluka = 'Karad';
      village = 'Karad';
    } else if (lat >= 16.2 && lat <= 17.0 && lng >= 73.8 && lng <= 74.6) {
      state = 'Maharashtra';
      district = 'Kolhapur';
      taluka = 'Shirol';
      village = 'Shirol';
    } else if (lat >= 16.5 && lat <= 17.3 && lng >= 74.2 && lng <= 75.4) {
      state = 'Maharashtra';
      district = 'Sangli';
      taluka = 'Miraj';
      village = 'Miraj';
    } else if (lat >= 19.4 && lat <= 20.5 && lng >= 75.0 && lng <= 76.0) {
      state = 'Maharashtra';
      district = 'Chhatrapati Sambhajinagar';
      taluka = 'Paithan';
      village = 'Paithan';
    } else if (lat >= 20.5 && lat <= 21.5 && lng >= 74.8 && lng <= 75.8) {
      state = 'Maharashtra';
      district = 'Jalgaon';
      taluka = 'Raver';
      village = 'Raver';
    } else if (lat >= 20.8 && lat <= 21.6 && lng >= 78.8 && lng <= 79.5) {
      state = 'Maharashtra';
      district = 'Nagpur';
      taluka = 'Katol';
      village = 'Katol';
    } else if (lat >= 18.3 && lat <= 19.4 && lng >= 73.6 && lng <= 74.6) {
      state = 'Maharashtra';
      district = 'Pune';
      taluka = 'Junnar';
      village = 'Junnar';
    } else if (lat >= 16.5 && lat <= 17.5 && lng >= 75.4 && lng <= 76.2) {
      // Karnataka — Vijayapura region
      state = 'Karnataka';
      district = 'Vijayapura';
      taluka = 'Indi';
      village = 'Indi';
    } else if (lat >= 15.6 && lat <= 16.8 && lng >= 74.2 && lng <= 75.2) {
      // Karnataka — Belagavi region
      state = 'Karnataka';
      district = 'Belagavi';
      taluka = 'Chikkodi';
      village = 'Chikkodi';
    } else if (lat >= 22.0 && lat <= 23.0 && lng >= 72.6 && lng <= 73.5) {
      // Gujarat — Anand region
      state = 'Gujarat';
      district = 'Anand';
      taluka = 'Anand';
      village = 'Anand';
    } else if (lat >= 21.5 && lat <= 22.5 && lng >= 75.3 && lng <= 76.2) {
      // Madhya Pradesh — Khargone region
      state = 'Madhya Pradesh';
      district = 'Khargone';
      taluka = 'Barwaha';
      village = 'Barwaha';
    } else if (lat >= 18.3 && lat <= 19.2 && lng >= 77.8 && lng <= 78.8) {
      // Telangana — Nizamabad region
      state = 'Telangana';
      district = 'Nizamabad';
      taluka = 'Armoor';
      village = 'Armoor';
    } else {
      // Outside surveyed agricultural clusters: mark dynamically by latitude coordinate
      state = 'India';
      district = 'GPS (${lat.toStringAsFixed(2)}° N)';
      taluka = 'Locality';
      village = 'Locality (${lng.toStringAsFixed(2)}° E)';
    }

    return DetectedLocation(
      latitude: lat,
      longitude: lng,
      accuracy: accuracy,
      accuracyRating: rating,
      timestamp: timestamp,
      state: state,
      district: district,
      taluka: taluka,
      village: village,
      source: 'GPS',
      isAutoDetected: true,
      isStale: isStale,
    );
  }
}

