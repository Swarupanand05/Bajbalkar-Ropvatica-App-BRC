import 'package:flutter/foundation.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/signalr_service.dart';
import '../models/group_models.dart';

class GroupNotifier extends ChangeNotifier {
  final ApiClient apiClient;
  final SignalRService? signalR;

  final Map<String, GroupDetails> _groups = {};
  bool _isLoading = false;
  String? _errorMessage;

  GroupNotifier({required this.apiClient, this.signalR}) {
    _initSignalRListeners();
  }

  Map<String, GroupDetails> get groups => _groups;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  GroupDetails? getGroup(String id) => _groups[id];

  void _initSignalRListeners() {
    if (signalR == null) return;

    final prevAdded = signalR!.onGroupParticipantAdded;
    signalR!.onGroupParticipantAdded = (gid, uid, role) {
      prevAdded?.call(gid, uid, role);
      handleParticipantAdded(gid, uid, role);
    };

    final prevRemoved = signalR!.onGroupParticipantRemoved;
    signalR!.onGroupParticipantRemoved = (gid, uid) {
      prevRemoved?.call(gid, uid);
      handleParticipantRemoved(gid, uid);
    };

    final prevRole = signalR!.onGroupParticipantRoleUpdated;
    signalR!.onGroupParticipantRoleUpdated = (gid, uid, role) {
      prevRole?.call(gid, uid, role);
      handleParticipantRoleUpdated(gid, uid, role);
    };

    final prevUpdated = signalR!.onGroupUpdated;
    signalR!.onGroupUpdated = (gid, details) {
      prevUpdated?.call(gid, details);
      handleGroupUpdated(gid, details);
    };

    final prevDeleted = signalR!.onGroupDeleted;
    signalR!.onGroupDeleted = (gid) {
      prevDeleted?.call(gid);
      handleGroupDeleted(gid);
    };
  }

  void handleParticipantAdded(String groupId, String userId, String role) {
    final existing = _groups[groupId];
    if (existing != null) {
      final updatedParticipants = List<GroupParticipant>.from(existing.participants);
      final idx = updatedParticipants.indexWhere((p) => p.userId == userId);
      if (idx >= 0) {
        updatedParticipants[idx] = updatedParticipants[idx].copyWith(
          hasLeft: false,
          isDeleted: false,
          role: role,
        );
      } else {
        updatedParticipants.add(
          GroupParticipant(userId: userId, role: role, joinedAt: DateTime.now()),
        );
      }
      _groups[groupId] = existing.copyWith(participants: updatedParticipants);
      notifyListeners();
    }
  }

  void handleParticipantRemoved(String groupId, String userId) {
    final existing = _groups[groupId];
    if (existing != null) {
      final updatedParticipants = List<GroupParticipant>.from(existing.participants);
      final idx = updatedParticipants.indexWhere((p) => p.userId == userId);
      if (idx >= 0) {
        updatedParticipants[idx] = updatedParticipants[idx].copyWith(hasLeft: true);
      }
      _groups[groupId] = existing.copyWith(participants: updatedParticipants);
      notifyListeners();
    }
  }

  void handleParticipantRoleUpdated(String groupId, String userId, String role) {
    final existing = _groups[groupId];
    if (existing != null) {
      final updatedParticipants = List<GroupParticipant>.from(existing.participants);
      final idx = updatedParticipants.indexWhere((p) => p.userId == userId);
      if (idx >= 0) {
        updatedParticipants[idx] = updatedParticipants[idx].copyWith(role: role);
        _groups[groupId] = existing.copyWith(participants: updatedParticipants);
        notifyListeners();
      }
    }
  }

  void handleGroupUpdated(String groupId, Map<String, dynamic> data) {
    final existing = _groups[groupId];
    if (existing != null) {
      _groups[groupId] = GroupDetails.fromJson(data);
      notifyListeners();
    }
  }

  void handleGroupDeleted(String groupId) {
    _groups.remove(groupId);
    notifyListeners();
  }

  Future<String?> createGroup({
    required String name,
    String? description,
    required List<String> participantUserIds,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ApiEndpoints.groups,
        data: {
          'name': name,
          'description': description,
          'participantUserIds': participantUserIds,
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final id = res.data['id']?.toString();
        if (id != null) {
          await fetchGroupDetails(id);
        }
        return id;
      }
      return null;
    } catch (e) {
      _errorMessage = 'Failed to create group: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupDetails?> fetchGroupDetails(String groupId) async {
    try {
      final res = await apiClient.get(ApiEndpoints.groupById(groupId));
      if (res.statusCode == 200) {
        final details = GroupDetails.fromJson(res.data);
        _groups[groupId] = details;
        notifyListeners();
        return details;
      }
    } catch (e) {
      debugPrint('[GroupNotifier] Error fetching group $groupId: $e');
    }
    return _groups[groupId];
  }

  Future<bool> addParticipants(String groupId, List<String> userIds) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.post(
        ApiEndpoints.groupParticipants(groupId),
        data: {'userIds': userIds},
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final updated = GroupDetails.fromJson(res.data);
        _groups[groupId] = updated;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to add participants: $e';
      debugPrint('[GroupNotifier] addParticipants error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> removeParticipant(String groupId, String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.delete(ApiEndpoints.groupParticipantById(groupId, userId));
      if (res.statusCode == 200 || res.statusCode == 204) {
        final existing = _groups[groupId];
        if (existing != null) {
          final updatedParticipants = List<GroupParticipant>.from(existing.participants);
          final idx = updatedParticipants.indexWhere((p) => p.userId == userId);
          if (idx >= 0) {
            updatedParticipants[idx] = updatedParticipants[idx].copyWith(hasLeft: true);
          }
          _groups[groupId] = existing.copyWith(participants: updatedParticipants);
        }
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to remove participant: $e';
      debugPrint('[GroupNotifier] removeParticipant error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateParticipantRole(String groupId, String userId, String role) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.put(
        ApiEndpoints.groupParticipantRole(groupId, userId),
        data: {'role': role},
      );

      if (res.statusCode == 200) {
        final updated = GroupDetails.fromJson(res.data);
        _groups[groupId] = updated;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to update participant role: $e';
      debugPrint('[GroupNotifier] updateParticipantRole error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateGroupDetails(
    String groupId, {
    String? name,
    String? description,
    String? avatarKey,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.put(
        ApiEndpoints.groupById(groupId),
        data: {
          if (name != null) 'name': name,
          if (description != null) 'description': description,
          if (avatarKey != null) 'avatarKey': avatarKey,
        },
      );

      if (res.statusCode == 200) {
        final updated = GroupDetails.fromJson(res.data);
        _groups[groupId] = updated;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to update group: $e';
      debugPrint('[GroupNotifier] updateGroupDetails error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateGroupSettings(
    String groupId, {
    String? whoCanSendMessages,
    String? whoCanEditGroupInfo,
    String? whoCanAddMembers,
    int? disappearingMessagesDuration,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.put(
        ApiEndpoints.groupSettings(groupId),
        data: {
          if (whoCanSendMessages != null) 'whoCanSendMessages': whoCanSendMessages,
          if (whoCanEditGroupInfo != null) 'whoCanEditGroupInfo': whoCanEditGroupInfo,
          if (whoCanAddMembers != null) 'whoCanAddMembers': whoCanAddMembers,
          if (disappearingMessagesDuration != null)
            'disappearingMessagesDuration': disappearingMessagesDuration,
        },
      );

      if (res.statusCode == 200) {
        final updated = GroupDetails.fromJson(res.data);
        _groups[groupId] = updated;
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to update settings: $e';
      debugPrint('[GroupNotifier] updateGroupSettings error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> leaveGroup(String groupId, String currentUserId) async {
    try {
      final res = await apiClient.post(ApiEndpoints.groupLeave(groupId));
      if (res.statusCode == 200 || res.statusCode == 204) {
        final existing = _groups[groupId];
        if (existing != null) {
          final updatedParticipants = List<GroupParticipant>.from(existing.participants);
          final idx = updatedParticipants.indexWhere((p) => p.userId == currentUserId);
          if (idx >= 0) {
            updatedParticipants[idx] = updatedParticipants[idx].copyWith(hasLeft: true);
          }
          _groups[groupId] = existing.copyWith(participants: updatedParticipants);
        }
        notifyListeners();
        return true;
      }
    } catch (_) {
      return removeParticipant(groupId, currentUserId);
    }
    return false;
  }

  Future<bool> deleteGroup(String groupId, {bool disband = false}) async {
    try {
      final res = await apiClient.delete(ApiEndpoints.groupDelete(groupId, disband: disband));
      if (res.statusCode == 200 || res.statusCode == 204) {
        _groups.remove(groupId);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('[GroupNotifier] deleteGroup error: $e');
    }
    return false;
  }

  Future<Map<String, String>?> getInviteCode(String groupId) async {
    try {
      final res = await apiClient.get(ApiEndpoints.groupInviteCode(groupId));
      if (res.statusCode == 200 && res.data is Map) {
        return {
          'code': res.data['code']?.toString() ?? '',
          'link': res.data['link']?.toString() ?? '',
        };
      }
    } catch (e) {
      debugPrint('[GroupNotifier] getInviteCode error: $e');
    }
    return null;
  }

  Future<Map<String, String>?> revokeInviteCode(String groupId) async {
    try {
      final res = await apiClient.post(ApiEndpoints.groupRevokeInvite(groupId));
      if (res.statusCode == 200 && res.data is Map) {
        return {
          'code': res.data['code']?.toString() ?? '',
          'link': res.data['link']?.toString() ?? '',
        };
      }
    } catch (e) {
      debugPrint('[GroupNotifier] revokeInviteCode error: $e');
    }
    return null;
  }

  Future<GroupDetails?> joinGroupByInvite(String code) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await apiClient.post(ApiEndpoints.groupJoinByInvite(code));
      if (res.statusCode == 200) {
        final details = GroupDetails.fromJson(res.data);
        _groups[details.id] = details;
        return details;
      }
      return null;
    } catch (e) {
      _errorMessage = 'Failed to join group: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
