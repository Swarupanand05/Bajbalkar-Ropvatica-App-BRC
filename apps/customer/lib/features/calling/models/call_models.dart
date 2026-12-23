enum CallType { voice, video }
enum CallStatus { ringing, active, ended, missed, declined }

class CallRecord {
  final String id;
  final String callerId;
  final String receiverId;
  final String? receiverName;
  final CallType type;
  final CallStatus status;
  final int durationSeconds;
  final String? endReason;
  final DateTime startedAt;

  CallRecord({
    required this.id,
    required this.callerId,
    required this.receiverId,
    this.receiverName,
    required this.type,
    required this.status,
    this.durationSeconds = 0,
    this.endReason,
    required this.startedAt,
  });

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    CallType parseType(dynamic t) => (t == 1 || t == 'Video') ? CallType.video : CallType.voice;
    CallStatus parseStatus(dynamic s) {
      if (s == 1 || s == 'Active') return CallStatus.active;
      if (s == 2 || s == 'Ended') return CallStatus.ended;
      if (s == 3 || s == 'Missed') return CallStatus.missed;
      if (s == 5 || s == 'Declined') return CallStatus.declined;
      return CallStatus.ringing;
    }

    return CallRecord(
      id: json['id'] ?? '',
      callerId: json['callerId'] ?? '',
      receiverId: json['receiverId'] ?? '',
      receiverName: json['receiverName'] ?? json['calleeName'],
      type: parseType(json['type']),
      status: parseStatus(json['status']),
      durationSeconds: json['durationSeconds'] ?? 0,
      endReason: json['endReason'],
      startedAt: json['startedAt'] != null ? DateTime.parse(json['startedAt']) : DateTime.now(),
    );
  }
}
