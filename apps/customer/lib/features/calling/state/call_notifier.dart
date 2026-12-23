import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/signalr_service.dart';
import '../../../core/services/webrtc_service.dart';
import '../models/call_models.dart';

class CallNotifier extends ChangeNotifier {
  final ApiClient apiClient;
  final SignalRService signalR;
  late final WebRtcService webrtc;

  String? _activeCallId;
  String? _targetUserId;
  CallStatus _status = CallStatus.ended;
  bool _isMuted = false;
  final bool _isSpeakerOn = true;
  int _callDuration = 0;
  List<CallRecord> _callHistory = [];
  Map<String, dynamic>? _incomingCallData;
  Timer? _callTimer;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  CallNotifier({required this.apiClient, required this.signalR}) {
    webrtc = WebRtcService(apiClient);
    _initListeners();
    // NOTE: Renderers are initialized lazily on first call to avoid blocking app startup.
  }

  String? get activeCallId => _activeCallId;
  CallStatus get status => _status;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  int get callDuration => _callDuration;
  List<CallRecord> get callHistory => _callHistory;
  Map<String, dynamic>? get incomingCallData => _incomingCallData;

  Future<void> _ensureRenderersInitialized() async {
    try {
      await localRenderer.initialize();
      await remoteRenderer.initialize();
    } catch (_) {}
  }

  void _initListeners() {
    signalR.onIncomingCall = (callSignal) {
      _incomingCallData = callSignal;
      _activeCallId = callSignal['callId']?.toString();
      _targetUserId = callSignal['callerId']?.toString();
      _status = CallStatus.ringing;
      notifyListeners();
    };

    signalR.onCallAnswered = (callId, answerSdp) async {
      if (callId == _activeCallId) {
        await webrtc.setRemoteAnswer(answerSdp);
        _status = CallStatus.active;
        _startTimer();
        notifyListeners();
      }
    };

    signalR.onIceCandidateReceived = (callId, senderId, candidate) async {
      if (callId == _activeCallId) {
        await webrtc.addIceCandidate(candidate);
      }
    };

    signalR.onCallEnded = (callId, reason, duration) {
      if (callId == _activeCallId) {
        _cleanupCall();
      }
    };

    signalR.onCallDeclined = (callId, reason) {
      if (callId == _activeCallId) {
        _cleanupCall();
      }
    };

    webrtc.onRemoteStreamAdded = (stream) {
      remoteRenderer.srcObject = stream;
      notifyListeners();
    };

    webrtc.onIceCandidateGenerated = (candidate) {
      if (_activeCallId != null && candidate.candidate != null) {
        if (signalR.isConnected && _targetUserId != null) {
          signalR.sendIceCandidate(
            callId: _activeCallId!,
            targetUserId: _targetUserId!,
            candidate: candidate.candidate!,
          );
        } else {
          apiClient.post(
            ApiEndpoints.callIceCandidate(_activeCallId!),
            data: {'candidate': candidate.candidate},
          );
        }
      }
    };
  }

  void _startTimer() {
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_status == CallStatus.active) {
        _callDuration++;
        notifyListeners();
      } else {
        _callTimer?.cancel();
      }
    });
  }

  Future<void> initiateCall({required String receiverId, bool isVideo = true}) async {
    _status = CallStatus.ringing;
    _targetUserId = receiverId;
    _callDuration = 0;
    notifyListeners();

    try {
      await _ensureRenderersInitialized();
      await webrtc.initializeMedia(isVideo: isVideo);
      localRenderer.srcObject = webrtc.localStream;
      await webrtc.initPeerConnection();
      final offerSdp = await webrtc.createOffer();

      final res = await apiClient.post(
        ApiEndpoints.callInitiate,
        data: {
          'receiverId': receiverId,
          'type': isVideo ? 1 : 0,
          'offerSdp': offerSdp,
        },
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        _activeCallId = res.data['id'];
      }
      notifyListeners();
    } catch (e) {
      _cleanupCall();
    }
  }

  Future<void> answerCall(String callId, String offerSdp, {bool isVideo = true}) async {
    _activeCallId = callId;
    _status = CallStatus.active;
    _callDuration = 0;
    notifyListeners();

    try {
      await _ensureRenderersInitialized();
      await webrtc.initializeMedia(isVideo: isVideo);
      localRenderer.srcObject = webrtc.localStream;
      await webrtc.initPeerConnection();
      final answerSdp = await webrtc.createAnswer(offerSdp);

      await apiClient.post(
        ApiEndpoints.callAnswer(callId),
        data: {'answerSdp': answerSdp},
      );

      _startTimer();
      notifyListeners();
    } catch (e) {
      _cleanupCall();
    }
  }

  Future<void> answerIncomingCall({bool isVideo = true}) async {
    if (_incomingCallData == null) return;
    final callId = _incomingCallData!['callId']?.toString() ?? _activeCallId;
    final offerSdp = _incomingCallData!['offerSdp']?.toString() ?? '';
    final typeStr = _incomingCallData!['type']?.toString().toLowerCase() ?? '';
    final callIsVideo = typeStr.contains('video') || isVideo;
    if (callId != null && offerSdp.isNotEmpty) {
      _incomingCallData = null;
      await answerCall(callId, offerSdp, isVideo: callIsVideo);
    }
  }

  Future<void> declineCall({String reason = 'declined'}) async {
    if (_activeCallId != null) {
      try {
        await apiClient.post(
          ApiEndpoints.callDecline(_activeCallId!),
          data: {'reason': reason},
        );
      } catch (_) {}
    }
    _cleanupCall();
  }

  Future<void> endCall() async {
    if (_activeCallId != null) {
      await apiClient.post(
        ApiEndpoints.callEnd(_activeCallId!),
        data: {'reason': 'normal_hangup'},
      );
    }
    _cleanupCall();
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    webrtc.toggleMute(_isMuted);
    notifyListeners();
  }

  void switchCamera() {
    webrtc.switchCamera();
  }

  void _cleanupCall() {
    _status = CallStatus.ended;
    _callTimer?.cancel();
    _callTimer = null;
    _activeCallId = null;
    _targetUserId = null;
    _incomingCallData = null;
    _callDuration = 0;
    webrtc.dispose();
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    notifyListeners();
  }

  Future<void> fetchHistory() async {
    try {
      final res = await apiClient.get(ApiEndpoints.callHistory);
      if (res.statusCode == 200) {
        final List list = res.data;
        _callHistory = list.map((c) => CallRecord.fromJson(c)).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching call history: $e');
    }
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    super.dispose();
  }
}
