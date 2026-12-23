import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/chat_media_service.dart';
import '../../../core/services/local_storage.dart';
import '../models/status_models.dart';

class StatusNotifier extends ChangeNotifier with WidgetsBindingObserver {
  final ApiClient apiClient;
  final LocalStorage storage;

  UserStatusGroup? _myStatusGroup;
  List<UserStatusGroup> _contactStatusGroups = [];
  bool _isLoading = false;
  StatusPrivacy _cachedPrivacy = StatusPrivacy.myContacts;

  StatusNotifier({required this.apiClient, required this.storage}) {
    WidgetsBinding.instance.addObserver(this);
    _loadFromCache();
    _loadCachedPrivacy();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchStatusFeed();
    }
  }

  UserStatusGroup? get myStatusGroup => _myStatusGroup;
  List<UserStatusGroup> get contactStatusGroups => _contactStatusGroups;
  bool get isLoading => _isLoading;
  StatusPrivacy get cachedStatusPrivacy => _cachedPrivacy;

  bool get hasMyActiveStatus =>
      _myStatusGroup != null && _myStatusGroup!.stories.isNotEmpty;

  Future<void> fetchFeed() => fetchStatusFeed();

  static const String _cacheKey = 'cached_my_status_group';

  void _loadFromCache() {
    try {
      final cachedStr = storage.prefs.getString(_cacheKey);
      if (cachedStr != null && cachedStr.isNotEmpty) {
        final data = jsonDecode(cachedStr) as Map<String, dynamic>;
        final group = UserStatusGroup.fromJson(data);
        // Filter out expired stories (>24h)
        final now = DateTime.now();
        final validStories = group.stories.where((s) => s.expiresAt.isAfter(now)).toList();
        if (validStories.isNotEmpty) {
          _myStatusGroup = group.copyWith(stories: validStories);
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('[StatusNotifier] Cache load error: $e');
    }
  }

  Future<void> _saveToCache() async {
    try {
      if (_myStatusGroup != null && _myStatusGroup!.stories.isNotEmpty) {
        await storage.prefs.setString(_cacheKey, jsonEncode(_myStatusGroup!.toJson()));
      } else {
        await storage.prefs.remove(_cacheKey);
      }
    } catch (e) {
      debugPrint('[StatusNotifier] Cache save error: $e');
    }
  }

  Future<void> fetchStatusFeed() async {
    _isLoading = true;
    notifyListeners();

    try {
      final currentUserId = storage.userId ?? '';
      final res = await apiClient.get(ApiEndpoints.statusesFeed);

      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        UserStatusGroup? fetchedMyGroup;
        final List<UserStatusGroup> fetchedContacts = [];

        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final group = UserStatusGroup.fromJson(item);
            if (group.userId == currentUserId || (currentUserId.isEmpty && fetchedMyGroup == null && list.first == item)) {
              fetchedMyGroup = group;
            } else {
              fetchedContacts.add(group);
            }
          }
        }

        if (fetchedMyGroup != null) {
          // Merge any optimistic uploading stories that haven't expired
          if (_myStatusGroup != null) {
            final pending = _myStatusGroup!.stories.where((s) => s.isUploading).toList();
            if (pending.isNotEmpty) {
              fetchedMyGroup = fetchedMyGroup.copyWith(
                stories: [...fetchedMyGroup.stories, ...pending],
              );
            }
          }
          _myStatusGroup = fetchedMyGroup;
          _saveToCache();
        }

        _contactStatusGroups = fetchedContacts;
      }
    } catch (e) {
      debugPrint('[StatusNotifier] Fetch status feed error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadCachedPrivacy() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final key = sp.getString('status_privacy_pref') ?? 'myContacts';
      _cachedPrivacy = StatusPrivacyExt.fromKey(key);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _savePrivacyPref(StatusPrivacy privacy) async {
    try {
      _cachedPrivacy = privacy;
      final sp = await SharedPreferences.getInstance();
      await sp.setString('status_privacy_pref', privacy.key);
    } catch (_) {}
  }

  Future<void> publishTextStatus(
    String text,
    Color color, {
    StatusPrivacy privacy = StatusPrivacy.myContacts,
    List<String> privacyExcludeIds = const [],
    List<String> privacyIncludeIds = const [],
    List<StatusActionChip> actionChips = const [],
  }) async {
    final textTrimmed = text.trim();
    if (textTrimmed.isEmpty) return;

    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final hexColor = '#${color.value.toRadixString(16).padLeft(8, '0').substring(2)}';
    final now = DateTime.now();

    final optimisticStory = StatusStory(
      id: tempId,
      statusType: 'text',
      textContent: textTrimmed,
      backgroundColor: color,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      isUploading: true,
      privacy: privacy,
      privacyExcludeIds: privacyExcludeIds,
      privacyIncludeIds: privacyIncludeIds,
      actionChips: actionChips,
    );

    _appendMyStory(optimisticStory);
    await _savePrivacyPref(privacy);

    try {
      final res = await apiClient.post(
        ApiEndpoints.statuses,
        data: {
          'statusType': 'text',
          'textContent': textTrimmed,
          'backgroundColor': hexColor,
          'privacy': privacy.key,
          'privacyExcludeIds': privacyExcludeIds,
          'privacyIncludeIds': privacyIncludeIds,
          'actionChips': actionChips.map((c) => c.toJson()).toList(),
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final d = res.data;
        final serverId = d['id']?.toString() ?? tempId;
        _replaceMyStoryId(tempId, serverId);
      }
      await fetchStatusFeed();
    } catch (e) {
      debugPrint('[StatusNotifier] Error publishing text status: $e');
      _markStoryUploadFailed(tempId);
    }
  }

  Future<void> publishMediaStatus(
    File file,
    String caption, {
    bool isVideo = false,
    StatusPrivacy privacy = StatusPrivacy.myContacts,
    List<String> privacyExcludeIds = const [],
    List<String> privacyIncludeIds = const [],
    List<StatusActionChip> actionChips = const [],
  }) async {
    final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now();

    final optimisticStory = StatusStory(
      id: tempId,
      statusType: isVideo ? 'video' : 'image',
      localPath: file.path,
      caption: caption,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      isUploading: true,
      privacy: privacy,
      privacyExcludeIds: privacyExcludeIds,
      privacyIncludeIds: privacyIncludeIds,
      actionChips: actionChips,
    );

    _appendMyStory(optimisticStory);
    await _savePrivacyPref(privacy);

    try {
      final uploaded = await ChatMediaService().uploadFile(
        file,
        mediaType: isVideo ? 'video' : 'image',
        token: storage.accessToken,
      );

      final storageKey = uploaded?.storageKey ??
          'status_${storage.userId ?? "usr"}_${DateTime.now().millisecondsSinceEpoch}.${isVideo ? "mp4" : "jpg"}';

      final res = await apiClient.post(
        ApiEndpoints.statuses,
        data: {
          'statusType': isVideo ? 'video' : 'image',
          'mediaStorageKey': storageKey,
          'caption': caption,
          'privacy': privacy.key,
          'privacyExcludeIds': privacyExcludeIds,
          'privacyIncludeIds': privacyIncludeIds,
          'actionChips': actionChips.map((c) => c.toJson()).toList(),
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final d = res.data;
        final serverId = d['id']?.toString() ?? tempId;
        final mediaUrl = d['mediaUrl']?.toString() ?? uploaded?.url;
        _replaceMyStoryId(tempId, serverId, mediaStorageKey: storageKey, mediaUrl: mediaUrl);
      }
      await fetchStatusFeed();
    } catch (e) {
      debugPrint('[StatusNotifier] Error publishing media status: $e');
      _markStoryUploadFailed(tempId);
    }
  }

  void _appendMyStory(StatusStory story) {
    final currentUserId = storage.userId ?? 'me';
    final userName = storage.userName ?? 'My status';

    if (_myStatusGroup == null) {
      _myStatusGroup = UserStatusGroup(
        userId: currentUserId,
        userName: userName,
        userAvatarKey: storage.userAvatar,
        stories: [story],
      );
    } else {
      _myStatusGroup = _myStatusGroup!.copyWith(
        stories: [..._myStatusGroup!.stories, story],
      );
    }
    notifyListeners();
    _saveToCache();
  }

  void _replaceMyStoryId(String tempId, String serverId, {String? mediaStorageKey, String? mediaUrl}) {
    if (_myStatusGroup == null) return;
    final updatedStories = _myStatusGroup!.stories.map((s) {
      if (s.id == tempId) {
        return s.copyWith(
          id: serverId,
          mediaStorageKey: mediaStorageKey ?? s.mediaStorageKey,
          mediaUrl: mediaUrl ?? s.mediaUrl,
          isUploading: false,
        );
      }
      return s;
    }).toList();

    _myStatusGroup = _myStatusGroup!.copyWith(stories: updatedStories);
    notifyListeners();
    _saveToCache();
  }

  void _markStoryUploadFailed(String tempId) {
    if (_myStatusGroup == null) return;
    final updatedStories = _myStatusGroup!.stories.map((s) {
      if (s.id == tempId) {
        return s.copyWith(isUploading: false);
      }
      return s;
    }).toList();
    _myStatusGroup = _myStatusGroup!.copyWith(stories: updatedStories);
    notifyListeners();
  }

  Future<void> markStoryViewed(String storyId) async {
    try {
      await apiClient.post(ApiEndpoints.statusView(storyId));
    } catch (_) {}
  }

  Future<void> deleteStory(String storyId) async {
    if (_myStatusGroup != null) {
      final updatedStories = _myStatusGroup!.stories.where((s) => s.id != storyId).toList();
      _myStatusGroup = _myStatusGroup!.copyWith(stories: updatedStories);
      notifyListeners();
      _saveToCache();
    }

    try {
      await apiClient.delete(ApiEndpoints.statusDelete(storyId));
    } catch (e) {
      debugPrint('[StatusNotifier] Error deleting story: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
