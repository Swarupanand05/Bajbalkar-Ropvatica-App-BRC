import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ropvatika_customer/core/services/local_storage.dart';
import 'package:ropvatika_customer/core/services/location_detection_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStorage Crop & GPS Coordinates Tests', () {
    late LocalStorage storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'test_jwt_token',
        'refresh_token': 'test_refresh_token',
        'customer_id': 'cust_123',
        'user_name': 'Santosh Bajbalkar',
        'user_phone': '+919876543210',
        'user_crop_name': 'Tomato',
        'user_crop_variety': 'Abhinav',
        'user_acres': 3.5,
        'user_village': 'Otur',
        'user_district': 'Pune',
        'user_latitude': 19.2625,
        'user_longitude': 73.8732,
      });

      final prefs = await SharedPreferences.getInstance();
      storage = LocalStorage(prefs);
    });

    test('Loads registered crop and land area correctly', () {
      expect(storage.userCropName, 'Tomato');
      expect(storage.userCropVariety, 'Abhinav');
      expect(storage.userAcres, 3.5);
      expect(storage.userVillage, 'Otur');
      expect(storage.userDistrict, 'Pune');
      expect(storage.userLatitude, 19.2625);
      expect(storage.userLongitude, 73.8732);
    });

    test('Updating crop details updates local storage immediately', () async {
      await storage.setUserCropName('Pomegranate');
      await storage.setUserCropVariety('Bhagwa');
      await storage.setUserAcres(5.0);

      expect(storage.userCropName, 'Pomegranate');
      expect(storage.userCropVariety, 'Bhagwa');
      expect(storage.userAcres, 5.0);
    });

    test('Updating GPS coordinates caches values in storage', () async {
      await storage.setUserLatitude(19.9975);
      await storage.setUserLongitude(73.7898);
      expect(storage.userLatitude, 19.9975);
      expect(storage.userLongitude, 73.7898);
    });

    test('clearAuth wipes auth tokens and customer session cleanly while preserving preferences', () async {
      expect(storage.accessToken, 'test_jwt_token');
      expect(storage.customerId, 'cust_123');

      await storage.clearAuth();

      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
      expect(storage.customerId, isNull);
    });
  });

  group('LocationDetectionService District Mapping Tests', () {
    test('Maps coordinates around Pune district properly', () {
      // 18.5204° N, 73.8567° E is Pune
      final result = LocationDetectionService.instance.mapCoordinatesToRegion(18.52, 73.85);
      expect(result.district, 'Pune');
    });

    test('Maps coordinates around Nashik district properly', () {
      // 19.9975° N, 73.7898° E is Nashik
      final result = LocationDetectionService.instance.mapCoordinatesToRegion(20.0, 73.79);
      expect(result.district, 'Nashik');
    });

    test('Maps coordinates around Solapur properly', () {
      // 17.6599° N, 75.9064° E is Solapur
      final result = LocationDetectionService.instance.mapCoordinatesToRegion(17.66, 75.90);
      expect(result.district, 'Solapur');
    });

    test('Returns unconfirmed empty location when GPS cannot resolve and no saved profile exists', () {
      final fallback = LocationDetectionService.instance.fallbackLocation();
      expect(fallback.district, '');
      expect(fallback.village, '');
      expect(fallback.source, 'None');
      expect(fallback.isAutoDetected, isFalse);
    });

    test('Preserves saved location from storage when GPS cannot resolve', () async {
      SharedPreferences.setMockInitialValues({
        'user_district': 'Anand',
        'user_village': 'Anand',
      });
      final prefs = await SharedPreferences.getInstance();
      final testStorage = LocalStorage(prefs);
      final fallback = LocationDetectionService.instance.fallbackLocation(storage: testStorage);
      expect(fallback.district, 'Anand');
      expect(fallback.village, 'Anand');
      expect(fallback.source, 'SavedProfile');
      expect(fallback.isAutoDetected, isFalse);
    });
  });
}
