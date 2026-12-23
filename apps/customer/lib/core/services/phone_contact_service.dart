import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../constants/api_endpoints.dart';
import '../database/chat_database_helper.dart';
import '../network/api_client.dart';

/// Native phone contact model representing a contact from the device's address book.
class NativePhoneContact {
  final String name;
  final String phone;
  final String normalizedPhone;
  final String? photoUri;
  final bool isRegistered;
  final String? userId;
  final String? avatarKey;
  final String? role;
  final String? about;
  final bool isOnline;
  final DateTime? lastSeenAt;

  const NativePhoneContact({
    required this.name,
    required this.phone,
    required this.normalizedPhone,
    this.photoUri,
    this.isRegistered = false,
    this.userId,
    this.avatarKey,
    this.role,
    this.about,
    this.isOnline = false,
    this.lastSeenAt,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'normalizedPhone': normalizedPhone,
    'photoUri': photoUri,
    'isRegistered': isRegistered ? 1 : 0,
    'userId': userId,
    'avatarKey': avatarKey,
    'role': role,
    'about': about,
    'isOnline': isOnline ? 1 : 0,
    'lastSeenAt': lastSeenAt?.toIso8601String(),
  };

  factory NativePhoneContact.fromMap(Map<String, dynamic> map) {
    return NativePhoneContact(
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      normalizedPhone: (map['normalizedPhone'] ?? map['phone'] ?? '').toString(),
      photoUri: map['photoUri']?.toString(),
      isRegistered: map['isRegistered'] == 1 || map['isRegistered'] == true,
      userId: map['userId']?.toString(),
      avatarKey: map['avatarKey']?.toString(),
      role: map['role']?.toString(),
      about: map['about']?.toString(),
      isOnline: map['isOnline'] == 1 || map['isOnline'] == true,
      lastSeenAt: map['lastSeenAt'] != null ? DateTime.tryParse(map['lastSeenAt'].toString()) : null,
    );
  }
}

/// Service to handle reading, synchronizing, and saving contacts in the phone's native address book.
class PhoneContactService {
  static const MethodChannel _channel = MethodChannel('com.ropvatika.customer/contacts');

  /// Checks whether READ_CONTACTS permission has been granted by the OS.
  static Future<bool> hasContactPermission() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('hasContactPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Prompts system runtime permission dialog for READ_CONTACTS and WRITE_CONTACTS.
  static Future<bool> requestContactPermission() async {
    try {
      final bool? granted = await _channel.invokeMethod<bool>('requestContactPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Fetches raw contacts stored in the device's address book via ContentResolver.
  static Future<List<Map<String, String>>> getNativePhoneContacts() async {
    try {
      final List? rawList = await _channel.invokeListMethod('getPhoneContacts');
      if (rawList == null) return [];
      return rawList.map((item) {
        if (item is Map) {
          return item.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
        }
        return <String, String>{};
      }).where((m) => m.isNotEmpty).toList();
    } catch (e) {
      debugPrint('[PhoneContactService] getNativePhoneContacts error: $e');
      return [];
    }
  }

  /// Normalizes phone number to standard E.164 format (+91 default).
  static String normalizePhoneNumber(String rawPhone, {String defaultCountryCode = '+91'}) {
    if (rawPhone.trim().isEmpty) return '';
    final digitsOnly = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return '';

    if (digitsOnly.length == 10) {
      return '$defaultCountryCode$digitsOnly';
    } else if (digitsOnly.length == 11 && digitsOnly.startsWith('0')) {
      return '$defaultCountryCode${digitsOnly.substring(1)}';
    } else if (digitsOnly.length == 12 && digitsOnly.startsWith('91')) {
      return '+$digitsOnly';
    } else if (rawPhone.trim().startsWith('+') && digitsOnly.length >= 7) {
      return '+$digitsOnly';
    }
    return digitsOnly.length >= 10 ? '$defaultCountryCode${digitsOnly.substring(digitsOnly.length - 10)}' : '';
  }

  /// Synchronizes device contacts with the Ropvatika backend API to discover registered contacts.
  /// Falls back to SQLite cached contacts if offline.
  static Future<({List<NativePhoneContact> registered, List<NativePhoneContact> unregistered})> syncContactsWithServer(
    ApiClient apiClient,
  ) async {
    final db = ChatDatabaseHelper.instance;

    // 1. Fetch contacts from native device storage
    final rawDeviceContacts = await getNativePhoneContacts();

    if (rawDeviceContacts.isEmpty) {
      // Offline or no native permission granted — return cached SQLite contacts
      final cached = await db.getPhoneContacts();
      final reg = cached.where((c) => c['isRegistered'] == 1).map(NativePhoneContact.fromMap).toList();
      final unreg = cached.where((c) => c['isRegistered'] != 1).map(NativePhoneContact.fromMap).toList();
      return (registered: reg, unregistered: unreg);
    }

    // 2. Prepare payload with deduplicated normalized phone numbers
    final payloadContacts = <Map<String, String>>[];
    final seen = <String>{};

    for (final c in rawDeviceContacts) {
      final name = c['name'] ?? '';
      final phone = c['phone'] ?? '';
      final norm = normalizePhoneNumber(phone);
      if (norm.isNotEmpty && !seen.contains(norm)) {
        seen.add(norm);
        payloadContacts.add({'name': name, 'phoneNumber': norm});
      }
    }

    try {
      final res = await apiClient.post(
        ApiEndpoints.syncContacts,
        data: {'contacts': payloadContacts},
      );

      if (res.statusCode == 200 && res.data is Map) {
        final regJson = res.data['registered'] as List? ?? [];
        final unregJson = res.data['unregistered'] as List? ?? [];

        final registeredList = <NativePhoneContact>[];
        final unregisteredList = <NativePhoneContact>[];
        final dbBatch = <Map<String, dynamic>>[];

        for (final item in regJson) {
          final phone = item['phoneNumber']?.toString() ?? '';
          final contact = NativePhoneContact(
            name: item['phoneBookName']?.toString() ?? item['appDisplayName']?.toString() ?? phone,
            phone: phone,
            normalizedPhone: phone,
            isRegistered: true,
            userId: item['userId']?.toString(),
            avatarKey: item['avatarKey']?.toString(),
            role: item['role']?.toString(),
            about: item['about']?.toString(),
            isOnline: item['isOnline'] == true,
            lastSeenAt: item['lastSeenAt'] != null ? DateTime.tryParse(item['lastSeenAt'].toString()) : null,
          );
          registeredList.add(contact);
          dbBatch.add(contact.toMap());
        }

        for (final item in unregJson) {
          final phone = item['phoneNumber']?.toString() ?? '';
          final contact = NativePhoneContact(
            name: item['phoneBookName']?.toString() ?? phone,
            phone: phone,
            normalizedPhone: phone,
            isRegistered: false,
          );
          unregisteredList.add(contact);
          dbBatch.add(contact.toMap());
        }

        // Persist fresh results into SQLite cache
        await db.savePhoneContacts(dbBatch);
        return (registered: registeredList, unregistered: unregisteredList);
      }
    } catch (e) {
      debugPrint('[PhoneContactService] Server sync failed, falling back to local database: $e');
    }

    // 3. Fallback to cached SQLite contacts or raw device contacts if API request fails
    final cached = await db.getPhoneContacts();
    if (cached.isNotEmpty) {
      final reg = cached.where((c) => c['isRegistered'] == 1).map(NativePhoneContact.fromMap).toList();
      final unreg = cached.where((c) => c['isRegistered'] != 1).map(NativePhoneContact.fromMap).toList();
      return (registered: reg, unregistered: unreg);
    }

    // If cache is empty, populate from raw device contacts so stored numbers are always visible
    final fallbackList = rawDeviceContacts.map((c) => NativePhoneContact(
      name: (c['name'] != null && c['name']!.isNotEmpty) ? c['name']! : (c['phone'] ?? ''),
      phone: c['phone'] ?? '',
      normalizedPhone: normalizePhoneNumber(c['phone'] ?? ''),
      photoUri: c['photoUri'],
      isRegistered: false,
    )).toList();
    return (registered: <NativePhoneContact>[], unregistered: fallbackList);
  }

  /// Opens the native contact editor prefilled with the contact details.
  static Future<bool> openContactEditor({
    required String name,
    required String phone,
    String? company,
    String? email,
    String? note,
  }) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('openContactEditor', {
        'name': name,
        'phone': phone,
        'company': company ?? '',
        'email': email ?? '',
        'note': note ?? '',
      });
      return success ?? true;
    } catch (e) {
      return false;
    }
  }

  /// Directly saves the contact into the phone's native contacts database via ContentResolver.
  /// Also stores in SQLite for immediate in-app availability.
  static Future<bool> saveContactDirect({
    required String name,
    required String phone,
    String? company,
    String? userId,
  }) async {
    final norm = normalizePhoneNumber(phone);
    try {
      final bool? success = await _channel.invokeMethod<bool>('saveContactDirect', {
        'name': name,
        'phone': phone,
        'company': company ?? '',
      });

      // Update SQLite local contacts
      await ChatDatabaseHelper.instance.saveSingleContact(
        name: name,
        phone: phone,
        normalizedPhone: norm.isNotEmpty ? norm : phone,
        isRegistered: userId != null,
        userId: userId,
      );

      return success ?? true;
    } catch (e) {
      // Fallback to opening the contact editor
      final res = await openContactEditor(name: name, phone: phone, company: company);
      if (res) {
        await ChatDatabaseHelper.instance.saveSingleContact(
          name: name,
          phone: phone,
          normalizedPhone: norm.isNotEmpty ? norm : phone,
          isRegistered: userId != null,
          userId: userId,
        );
      }
      return res;
    }
  }

  /// Opens the blank new contact creation screen in the phone's Contacts app.
  static Future<bool> openNewContact() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('openNewContact');
      return success ?? true;
    } catch (e) {
      return false;
    }
  }

  /// Opens the phone's native Contacts app to view saved contacts.
  static Future<bool> openContactsApp() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('openContactsApp');
      return success ?? true;
    } catch (e) {
      return false;
    }
  }
}
