enum VideoCallStatus { ended, missed, declined, busy, ongoing, unknown }

VideoCallStatus _parseStatus(String? raw, int durationSeconds) {
  switch (raw) {
    case 'ended':
      return durationSeconds > 0 ? VideoCallStatus.ended : VideoCallStatus.missed;
    case 'missed':
      return VideoCallStatus.missed;
    case 'declined':
      return VideoCallStatus.declined;
    case 'busy':
      return VideoCallStatus.busy;
    case 'ongoing':
      return VideoCallStatus.ongoing;
    default:
      return VideoCallStatus.unknown;
  }
}

class VideoCallLog {
  final String callUuid;
  final int callerId;
  final int calleeId;
  final String channelName;
  final VideoCallStatus status;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const VideoCallLog({
    required this.callUuid,
    required this.callerId,
    required this.calleeId,
    required this.channelName,
    required this.status,
    this.startedAt,
    this.endedAt,
    this.durationSeconds = 0,
    this.createdAt,
    this.updatedAt,
  });

  DateTime? get sortTime => endedAt ?? startedAt ?? createdAt ?? updatedAt;

  bool get isMissedType =>
      status == VideoCallStatus.missed ||
          status == VideoCallStatus.declined ||
          status == VideoCallStatus.busy;

  String get formattedDuration {
    final m = (durationSeconds ~/ 60).toString();
    final s = (durationSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Short one-line label for the chat-list preview.
  /// [otherUserName] is optional — pass it wherever you have it (chat room
  /// screen, chat list) to get "Priya declined the call"; omit it anywhere
  /// else and it falls back to the old generic wording so nothing breaks.
  String previewLabel(int myId, [String? otherUserName]) {
    final isOutgoing = callerId == myId;
    final other = (otherUserName != null && otherUserName.isNotEmpty) ? otherUserName : null;

    if (status == VideoCallStatus.declined) {
      // Decline is always done by the callee. If I was the caller, the
      // OTHER person (the callee) declined it — show their name.
      if (isOutgoing) return other != null ? '📹 $other declined the call' : '📹 Call declined';
      return '📹 You declined the call';
    }
    if (status == VideoCallStatus.busy) {
      if (isOutgoing) return other != null ? '📹 $other was busy' : '📹 User was busy';
      return '📹 You were busy';
    }
    if (isMissedType) {
      return isOutgoing ? '📹 No answer' : '📹 Missed video call';
    }
    return isOutgoing
        ? '📹 Outgoing video call · $formattedDuration'
        : '📹 Incoming video call · $formattedDuration';
  }

  /// Label used inside the chat history call-log bubble. Same optional
  /// [otherUserName] behaviour as [previewLabel].
  String timelineLabel(int myId, [String? otherUserName]) {
    final isOutgoing = callerId == myId;
    final other = (otherUserName != null && otherUserName.isNotEmpty) ? otherUserName : null;

    if (status == VideoCallStatus.declined) {
      if (isOutgoing) return other != null ? '$other declined the call' : 'Call declined';
      return 'You declined the call';
    }
    if (status == VideoCallStatus.busy) {
      if (isOutgoing) return other != null ? '$other was busy' : 'User was busy';
      return 'You were busy';
    }
    if (isMissedType) {
      return isOutgoing ? 'No answer' : 'Missed video call';
    }
    return '${isOutgoing ? "Outgoing" : "Incoming"} video call · $formattedDuration';
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  factory VideoCallLog.fromJson(Map<String, dynamic> json) {
    final duration = (json['durationSeconds'] as num?)?.toInt() ?? 0;
    return VideoCallLog(
      callUuid: json['callUuid']?.toString() ?? '',
      callerId: (json['callerId'] as num?)?.toInt() ?? 0,
      calleeId: (json['calleeId'] as num?)?.toInt() ?? 0,
      channelName: json['channelName']?.toString() ?? '',
      status: _parseStatus(json['status'] as String?, duration),
      startedAt: _parseDate(json['startedAt']),
      endedAt: _parseDate(json['endedAt']),
      durationSeconds: duration,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }
}