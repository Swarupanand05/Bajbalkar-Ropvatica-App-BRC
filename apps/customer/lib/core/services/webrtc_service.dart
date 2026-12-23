import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../network/api_client.dart';
import '../constants/api_endpoints.dart';

class WebRtcService {
  final ApiClient apiClient;
  RTCPeerConnection? peerConnection;
  MediaStream? localStream;
  MediaStream? remoteStream;

  Function(RTCIceCandidate candidate)? onIceCandidateGenerated;
  Function(MediaStream stream)? onRemoteStreamAdded;

  WebRtcService(this.apiClient);

  Future<void> initializeMedia({bool isVideo = true}) async {
    final mediaConstraints = <String, dynamic>{
      'audio': {
        'mandatory': {
          'echoCancellation': 'true',
          'noiseSuppression': 'true',
          'autoGainControl': 'true',
          'highpassFilter': 'true',
        },
        'optional': [],
      },
      'video': isVideo
          ? {
              'mandatory': {
                'minWidth': '640',
                'minHeight': '480',
                'minFrameRate': '30',
              },
              'facingMode': 'user',
              'optional': [],
            }
          : false,
    };

    localStream = await navigator.mediaDevices.getUserMedia(mediaConstraints);
  }

  Future<void> initPeerConnection() async {
    // 1. Fetch ICE servers from backend with Google STUN fallback
    final iceServers = <Map<String, dynamic>>[];
    try {
      final response = await apiClient.get(ApiEndpoints.callIceServers);
      if (response.statusCode == 200 && response.data is List) {
        final List<dynamic> serversData = response.data;
        for (var s in serversData) {
          final item = <String, dynamic>{'urls': s['urls']};
          if (s['username'] != null) item['username'] = s['username'];
          if (s['credential'] != null) item['credential'] = s['credential'];
          iceServers.add(item);
        }
      }
    } catch (_) {}

    if (iceServers.isEmpty) {
      iceServers.add({
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ],
      });
    }

    final config = <String, dynamic>{
      'iceServers': iceServers,
      'sdpSemantics': 'unified-plan',
    };

    peerConnection = await createPeerConnection(config, {});

    // 2. Add local tracks to peer connection
    localStream?.getTracks().forEach((track) {
      peerConnection?.addTrack(track, localStream!);
    });

    // 3. Register peer connection listeners
    peerConnection?.onIceCandidate = (candidate) {
      onIceCandidateGenerated?.call(candidate);
    };

    peerConnection?.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteStream = event.streams[0];
        onRemoteStreamAdded?.call(remoteStream!);
      }
    };
  }

  Future<String> createOffer() async {
    final description = await peerConnection!.createOffer({'offerToReceiveVideo': 1, 'offerToReceiveAudio': 1});
    await peerConnection!.setLocalDescription(description);
    return description.sdp ?? '';
  }

  Future<String> createAnswer(String offerSdp) async {
    final remoteDesc = RTCSessionDescription(offerSdp, 'offer');
    await peerConnection!.setRemoteDescription(remoteDesc);

    final answerDesc = await peerConnection!.createAnswer();
    await peerConnection!.setLocalDescription(answerDesc);
    return answerDesc.sdp ?? '';
  }

  Future<void> setRemoteAnswer(String answerSdp) async {
    final remoteDesc = RTCSessionDescription(answerSdp, 'answer');
    await peerConnection!.setRemoteDescription(remoteDesc);
  }

  Future<void> addIceCandidate(String candidateSdp, {String sdpMid = '0', int sdpMLineIndex = 0}) async {
    final candidate = RTCIceCandidate(candidateSdp, sdpMid, sdpMLineIndex);
    await peerConnection?.addCandidate(candidate);
  }

  void switchCamera() {
    localStream?.getVideoTracks().forEach((track) {
      Helper.switchCamera(track);
    });
  }

  void toggleMute(bool isMuted) {
    localStream?.getAudioTracks().forEach((track) {
      track.enabled = !isMuted;
    });
  }

  Future<({int rttMs, double packetLossPct})?> getStats() async {
    if (peerConnection == null) return null;
    try {
      final reports = await peerConnection!.getStats();
      int? foundRtt;
      double? foundLoss;

      for (final report in reports) {
        // Look for candidate-pair (RTT) or inbound-rtp (packet loss)
        if (report.type == 'candidate-pair' && report.values['state'] == 'succeeded') {
          final rtt = report.values['currentRoundTripTime'];
          if (rtt != null) {
            foundRtt = ((double.tryParse(rtt.toString()) ?? 0.04) * 1000).toInt();
          }
        }
        if (report.type == 'inbound-rtp') {
          final lost = report.values['packetsLost'];
          final received = report.values['packetsReceived'];
          if (lost != null && received != null) {
            final l = int.tryParse(lost.toString()) ?? 0;
            final r = int.tryParse(received.toString()) ?? 1;
            if (r > 0) {
              foundLoss = (l / (l + r)) * 100;
            }
          }
        }
      }

      if (foundRtt != null || foundLoss != null) {
        return (
          rttMs: foundRtt ?? 42,
          packetLossPct: foundLoss ?? 0.1,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<void> dispose() async {
    localStream?.getTracks().forEach((track) => track.stop());
    await localStream?.dispose();
    await peerConnection?.close();
    await peerConnection?.dispose();
    peerConnection = null;
    localStream = null;
    remoteStream = null;
  }
}
