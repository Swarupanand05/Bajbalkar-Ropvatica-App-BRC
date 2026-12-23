import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiEndpoints {
  // Base URLs (Supports compile-time --dart-define=API_BASE_URL=... and dynamically falls back to Android Emulator 10.0.2.2 vs Web/Desktop localhost)
  static String get baseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) {
      return configured;
    }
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

  static String get hubUrl => '$baseUrl/hubs/chat';

  // 1. Auth & Profile
  static String get sendOtp => '$baseUrl/api/auth/otp/send';
  static String get verifyOtp => '$baseUrl/api/auth/otp/verify';
  static String get firebaseLogin => '$baseUrl/api/auth/firebase-login';
  static String get refreshToken => '$baseUrl/api/auth/token/refresh';
  static String get userMe => '$baseUrl/api/users/me';
  static String userById(String id) => '$baseUrl/api/users/$id';
  static String userPresence(String id) => '$baseUrl/api/users/$id/presence';
  static String userSearch(String query) => '$baseUrl/api/users/search?query=$query';
  static String get userContacts => '$baseUrl/api/users/search?take=50';
  static String get syncContacts => '$baseUrl/api/users/contacts/sync';
  static String get registerDeviceToken => '$baseUrl/api/users/me/device-token';

  // 2. Messaging & Conversations
  static String get conversations => '$baseUrl/api/conversations';
  static String get directConversation => '$baseUrl/api/conversations/direct';
  static String conversationMessages(String convId) => '$baseUrl/api/conversations/$convId/messages';
  static String markConversationRead(String convId) => '$baseUrl/api/conversations/$convId/read';
  static String messageReactions(String msgId) => '$baseUrl/api/messages/$msgId/reactions';
  static String messageAction(String msgId) => '$baseUrl/api/messages/$msgId';
  static String starMessage(String msgId) => '$baseUrl/api/conversations/messages/$msgId/star';
  static String get starredMessages => '$baseUrl/api/conversations/messages/starred';

  // 3. Media & Storage
  static String get mediaUploadUrl => '$baseUrl/api/media/upload-url';
  static String get mediaDirectUpload => '$baseUrl/api/media/upload';
  static String get mediaDownloadUrl => '$baseUrl/api/media/download-url';
  static String mediaFile(String key) => '$baseUrl/api/media/file/${Uri.encodeComponent(key)}';
  static String get mediaProcess => '$baseUrl/api/media/process';

  // 4. Farmer CRM & Advisory
  static String get farmerProfile => '$baseUrl/api/farmers/profile';
  static String get farmerMe => '$baseUrl/api/farmers/me';
  static String get farmerCrops => '$baseUrl/api/farmers/crops';
  static String farmerCropById(String cropId) => '$baseUrl/api/farmers/crops/$cropId';
  static String farmerSearch({String? crop, String? village, String? district, String? segment, int skip = 0, int take = 20}) {
    final params = <String>[];
    if (crop != null && crop.isNotEmpty) params.add('crop=${Uri.encodeComponent(crop)}');
    if (village != null && village.isNotEmpty) params.add('village=${Uri.encodeComponent(village)}');
    if (district != null && district.isNotEmpty) params.add('district=${Uri.encodeComponent(district)}');
    if (segment != null && segment.isNotEmpty) params.add('segment=${Uri.encodeComponent(segment)}');
    params.add('skip=$skip');
    params.add('take=$take');
    return '$baseUrl/api/farmers/search?${params.join('&')}';
  }
  static String get advisoryTickets => '$baseUrl/api/advisory/tickets';
  static String get myAdvisoryTickets => '$baseUrl/api/advisory/tickets/my-tickets';
  static String get consultantQueue => '$baseUrl/api/advisory/tickets/consultant-queue';
  static String prescribeTicket(String id) => '$baseUrl/api/advisory/tickets/$id/prescribe';
  static String assignTicket(String id) => '$baseUrl/api/advisory/tickets/$id/assign';
  static String closeAdvisoryTicket(String id) => '$baseUrl/api/advisory/tickets/$id/close';

  // 5. Groups & Broadcast Channels
  static String get groups => '$baseUrl/api/groups';
  static String groupById(String id) => '$baseUrl/api/groups/$id';
  static String groupParticipants(String id) => '$baseUrl/api/groups/$id/participants';
  static String groupParticipantById(String id, String userId) => '$baseUrl/api/groups/$id/participants/$userId';
  static String groupParticipantRole(String id, String userId) => '$baseUrl/api/groups/$id/participants/$userId/role';
  static String groupSettings(String id) => '$baseUrl/api/groups/$id/settings';
  static String groupLeave(String id) => '$baseUrl/api/groups/$id/leave';
  static String groupDelete(String id, {bool disband = false}) => '$baseUrl/api/groups/$id?disband=$disband';
  static String groupInviteCode(String id) => '$baseUrl/api/groups/$id/invite-code';
  static String groupRevokeInvite(String id) => '$baseUrl/api/groups/$id/invite-code/revoke';
  static String groupInvitePreview(String code) => '$baseUrl/api/groups/invite/$code';
  static String groupJoinByInvite(String code) => '$baseUrl/api/groups/invite/$code/join';
  static String get channels => '$baseUrl/api/channels';
  static String channelById(String id) => '$baseUrl/api/channels/$id';
  static String channelSubscribe(String id) => '$baseUrl/api/channels/$id/subscribe';
  static String channelUnsubscribe(String id) => '$baseUrl/api/channels/$id/unsubscribe';
  static String channelPosts(String id) => '$baseUrl/api/channels/$id/posts';

  // 6. WebRTC Calling
  static String get callInitiate => '$baseUrl/api/calls/initiate';
  static String get callIceServers => '$baseUrl/api/calls/ice-servers';
  static String get callHistory => '$baseUrl/api/calls/history';
  static String callById(String id) => '$baseUrl/api/calls/$id';
  static String callAnswer(String id) => '$baseUrl/api/calls/$id/answer';
  static String callIceCandidate(String id) => '$baseUrl/api/calls/$id/ice-candidate';
  static String callEnd(String id) => '$baseUrl/api/calls/$id/end';
  static String callDecline(String id) => '$baseUrl/api/calls/$id/decline';

  // 7. Admin — Case Status Dashboard
  static String get adminCaseStatusSummary => '$baseUrl/api/admin/case-status-summary';
  static String get adminFarmerCount => '$baseUrl/api/admin/farmer-count';

  // 8. Ephemeral Statuses / Stories (24h)
  static String get statuses => '$baseUrl/api/statuses';
  static String get statusesFeed => '$baseUrl/api/statuses/feed';
  static String get myStatus => '$baseUrl/api/statuses/my';
  static String statusView(String id) => '$baseUrl/api/statuses/$id/view';
  static String statusDelete(String id) => '$baseUrl/api/statuses/$id';

  // 9. AI Diagnostics & Marathi Voice Processing
  static String get aiDiagnoseImage => '$baseUrl/api/ai/diagnose-image';
  static String get aiTranscribeVoice => '$baseUrl/api/ai/transcribe-voice';
  static String get botChat => '$baseUrl/api/bot/chat';
  static String get botVoice => '$baseUrl/api/bot/synthesize-voice';

  // 10. OpenWA WhatsApp Gateway
  static String get openWaStatus => '$baseUrl/api/openwa/status';
  static String get openWaQr => '$baseUrl/api/openwa/qr';
  static String nurseryWhatsAppDeepLink({String phone = "919876543210", String text = "नमस्कार रोपवाटिका, मला पीक सल्ला हवा आहे."}) =>
      'https://wa.me/$phone?text=${Uri.encodeComponent(text)}';

  // 11. Staff Device Linking & Shared Operations
  static String get businessDevices => '$baseUrl/api/business/devices';
  static String get businessDeviceQrGenerate => '$baseUrl/api/business/devices/qr/generate';
  static String get businessDeviceQrClaim => '$baseUrl/api/business/devices/qr/claim';
  static String businessDeviceRevoke(String deviceId) => '$baseUrl/api/business/devices/$deviceId/revoke';
  static String sharedInbox({String? category, String? memberId}) {
    final params = <String>[];
    if (category != null && category.isNotEmpty) params.add('category=${Uri.encodeComponent(category)}');
    if (memberId != null && memberId.isNotEmpty) params.add('memberId=${Uri.encodeComponent(memberId)}');
    return params.isEmpty ? '$baseUrl/api/business/inbox' : '$baseUrl/api/business/inbox?${params.join('&')}';
  }
  static String sharedInboxClaim(String ticketId) => '$baseUrl/api/business/inbox/tickets/$ticketId/claim';
  static String sharedInboxRelease(String ticketId) => '$baseUrl/api/business/inbox/tickets/$ticketId/release';
  static String sharedInboxViewing(String ticketId) => '$baseUrl/api/business/inbox/tickets/$ticketId/viewing';

  // 12. Micro-Climate Weather & Safe Spray Window
  static String weatherSprayWindow({String? district, String? taluka}) {
    final d = Uri.encodeComponent(district ?? 'Pune');
    final t = Uri.encodeComponent(taluka ?? 'Junnar');
    return '$baseUrl/api/weather/spray-window?district=$d&taluka=$t';
  }

  // 13. Targeted Broadcast Announcement Campaigns
  static String get campaigns => '$baseUrl/api/campaigns';
  static String campaignById(String id) => '$baseUrl/api/campaigns/$id';
  static String campaignLaunch(String id) => '$baseUrl/api/campaigns/$id/launch';
  static String campaignStats(String id) => '$baseUrl/api/campaigns/$id/stats';

  // 14. Nationwide Location & Nearby Farmers
  static String get locationStates => '$baseUrl/api/location/states';
  static String locationDistricts(String state) => '$baseUrl/api/location/districts?state=${Uri.encodeComponent(state)}';
  static String locationTalukas(String state, String district) => '$baseUrl/api/location/talukas?state=${Uri.encodeComponent(state)}&district=${Uri.encodeComponent(district)}';
  static String locationVillages(String state, String district, String taluka) => '$baseUrl/api/location/villages?state=${Uri.encodeComponent(state)}&district=${Uri.encodeComponent(district)}&taluka=${Uri.encodeComponent(taluka)}';
  static String nearbyFarmers({required double latitude, required double longitude, double radiusKm = 25.0, int limit = 20}) =>
      '$baseUrl/api/location/nearby-farmers?latitude=$latitude&longitude=$longitude&radiusKm=$radiusKm&limit=$limit';

  // 15. Backup & Restore Endpoints
  static String backupCreate({bool includeMedia = false, String frequency = 'Daily'}) =>
      '$baseUrl/api/backup/create?includeMedia=$includeMedia&frequency=$frequency';
  static String get backupLatest => '$baseUrl/api/backup/latest';
  static String get backupExport => '$baseUrl/api/backup/export';
  static String get backupRestore => '$baseUrl/api/backup/restore';
}
