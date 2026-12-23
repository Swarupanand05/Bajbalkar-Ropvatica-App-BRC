import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/channel_models.dart';

class ChannelNotifier extends ChangeNotifier {
  final ApiClient apiClient;

  List<ChannelSummary> _channels = [];
  final Map<String, List<ChannelPost>> _postsByChannel = {};
  final Set<String> _subscribedIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  ChannelNotifier({required this.apiClient});

  List<ChannelSummary> get channels => _channels;
  List<ChannelSummary> get subscribedChannels =>
      _channels.where((c) => _subscribedIds.contains(c.id) || c.isSubscribed).toList();
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool isSubscribed(String channelId) =>
      _subscribedIds.contains(channelId) ||
      _channels.any((c) => c.id == channelId && c.isSubscribed);

  List<ChannelPost> getPostsForChannel(String channelId) =>
      _postsByChannel[channelId] ?? const [];

  Future<void> fetchPublicChannels() => fetchChannels();

  Future<void> fetchChannels() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.get(ApiEndpoints.channels);
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        _channels = list.map((c) => ChannelSummary.fromJson(c)).toList();
        for (final ch in _channels) {
          if (ch.isSubscribed) {
            _subscribedIds.add(ch.id);
          }
        }
      }
    } catch (e) {
      _errorMessage = 'Error fetching channels: $e';
      debugPrint('[ChannelNotifier] Error fetching channels: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> subscribeToChannel(String channelId) async {
    _subscribedIds.add(channelId);
    _updateChannelSubscription(channelId, true);
    notifyListeners();

    try {
      final res = await apiClient.post(ApiEndpoints.channelSubscribe(channelId));
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[ChannelNotifier] Error subscribing to channel: $e');
      _subscribedIds.remove(channelId);
      _updateChannelSubscription(channelId, false);
      notifyListeners();
      return false;
    }
  }

  Future<bool> unsubscribeFromChannel(String channelId) async {
    _subscribedIds.remove(channelId);
    _updateChannelSubscription(channelId, false);
    notifyListeners();

    try {
      final res = await apiClient.post(ApiEndpoints.channelUnsubscribe(channelId));
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (e) {
      debugPrint('[ChannelNotifier] Error unsubscribing from channel: $e');
      _subscribedIds.add(channelId);
      _updateChannelSubscription(channelId, true);
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleSubscribe(String channelId, bool isSubscribed) async {
    if (isSubscribed) {
      await unsubscribeFromChannel(channelId);
    } else {
      await subscribeToChannel(channelId);
    }
  }

  void _updateChannelSubscription(String channelId, bool isSubscribed) {
    final idx = _channels.indexWhere((c) => c.id == channelId);
    if (idx != -1) {
      final old = _channels[idx];
      final newCount = isSubscribed
          ? old.subscriberCount + 1
          : (old.subscriberCount > 0 ? old.subscriberCount - 1 : 0);
      _channels[idx] = old.copyWith(
        isSubscribed: isSubscribed,
        subscriberCount: newCount,
      );
    }
  }

  Future<List<ChannelPost>> fetchPosts(String channelId) async {
    try {
      final res = await apiClient.get(ApiEndpoints.channelPosts(channelId));
      if (res.statusCode == 200 && res.data is List) {
        final List list = res.data;
        final posts = list.map((p) => ChannelPost.fromJson(p)).toList();
        _postsByChannel[channelId] = posts;
        notifyListeners();
        return posts;
      }
    } catch (e) {
      debugPrint('[ChannelNotifier] Error fetching posts: $e');
    }
    return _postsByChannel[channelId] ?? [];
  }
}
