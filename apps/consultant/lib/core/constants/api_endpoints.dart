import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ConsultantApiEndpoints {
  // Base URLs (Dynamically detects Android Emulator 10.0.2.2 vs Web/Desktop localhost)
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:5118';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:5118';
      }
    } catch (_) {}
    return 'http://localhost:5118';
  }

  static String get hubUrl  => '$baseUrl/hubs/chat';

  // Auth
  static String get sendOtp    => '$baseUrl/api/auth/otp/send';
  static String get verifyOtp  => '$baseUrl/api/auth/otp/verify';
  static String get refreshToken => '$baseUrl/api/auth/token/refresh';
  static String get logout     => '$baseUrl/api/auth/logout';
  static String get userMe     => '$baseUrl/api/users/me';

  // Advisory Tickets
  static String get advisoryTickets      => '$baseUrl/api/advisory/tickets';
  static String get sharedInboxTickets   => '$baseUrl/api/advisory/tickets/shared-inbox';
  static String get myAssignedTickets    => '$baseUrl/api/advisory/tickets/assigned';
  static String ticketById(String id)      => '$baseUrl/api/advisory/tickets/$id';
  static String assignTicket(String id)    => '$baseUrl/api/advisory/tickets/$id/assign';
  static String addPrescription(String id) => '$baseUrl/api/advisory/tickets/$id/prescriptions';
  static String closeTicket(String id)     => '$baseUrl/api/advisory/tickets/$id/close';

  // Conversations / Chat
  static String get conversations => '$baseUrl/api/conversations';
  static String convMessages(String convId) => '$baseUrl/api/conversations/$convId/messages';
  static String markRead(String convId)     => '$baseUrl/api/conversations/$convId/read';

  // Media
  static String get mediaUploadUrl    => '$baseUrl/api/media/upload-url';
  static String get mediaDirectUpload => '$baseUrl/api/media/upload';

  // Farmers / CRM
  static String get farmers         => '$baseUrl/api/farmers';
  static String farmerById(String id) => '$baseUrl/api/farmers/$id';

  // Channels & Campaigns
  static String get channels  => '$baseUrl/api/channels';
  static String get campaigns => '$baseUrl/api/campaigns';

  // WebRTC
  static String get callInitiate => '$baseUrl/api/calls/initiate';
  static String get callHistory  => '$baseUrl/api/calls/history';
  static String callById(String id)      => '$baseUrl/api/calls/$id';
  static String callAnswer(String id)    => '$baseUrl/api/calls/$id/answer';
  static String callEnd(String id)       => '$baseUrl/api/calls/$id/end';

  // Admin Dashboard
  static String get adminCaseStatusSummary => '$baseUrl/api/admin/case-status-summary';
  static String get adminFarmerCount       => '$baseUrl/api/admin/farmer-count';
}
