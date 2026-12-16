class IncomingCallPayload {
  final String callId;
  final int callerId;
  final String? callerName;
  final String channelName;
  final String? callerAvatar;

  const IncomingCallPayload({
    required this.callId,
    required this.callerId,
    required this.channelName,
    this.callerName,
    this.callerAvatar,
  });

  factory IncomingCallPayload.fromJson(Map<String, dynamic> json) {
    return IncomingCallPayload(
      callId: json['callId']?.toString() ?? '',
      callerId: (json['callerId'] as num?)?.toInt() ?? 0,
      callerName: json['callerName'] as String?,
      channelName: json['channelName'] as String? ?? '',
      callerAvatar: json['callerAvatar'] as String?,
    );
  }
}

class CallAcceptedPayload {
  final String callId;
  final String channelName;
  final String agoraToken;
  final int? uid;

  const CallAcceptedPayload({
    required this.callId,
    required this.channelName,
    required this.agoraToken,
    this.uid,
  });

  factory CallAcceptedPayload.fromJson(Map<String, dynamic> json) {
    return CallAcceptedPayload(
      callId: json['callId']?.toString() ?? '',
      channelName: json['channelName'] as String? ?? '',
      agoraToken: json['agoraToken'] as String? ?? '',
      uid: (json['uid'] as num?)?.toInt(),
    );
  }
}

class CallRequestResult {
  final bool success;
  final String callId;
  final bool emitted;

  const CallRequestResult({
    required this.success,
    required this.callId,
    required this.emitted,
  });

  factory CallRequestResult.fromJson(Map<String, dynamic> json) {
    return CallRequestResult(
      success: json['success'] as bool? ?? false,
      callId: json['callId']?.toString() ?? '',
      emitted: json['emitted'] as bool? ?? false,
    );
  }
}

class CallRespondResult {
  final bool success;
  final String callId;
  final String channelName;
  final String agoraToken;
  final int? uid;

  const CallRespondResult({
    required this.success,
    required this.callId,
    required this.channelName,
    required this.agoraToken,
    this.uid,
  });

  factory CallRespondResult.fromJson(Map<String, dynamic> json) {
    return CallRespondResult(
      success: json['success'] as bool? ?? false,
      callId: json['callId']?.toString() ?? '',
      channelName: json['channelName'] as String? ?? '',
      agoraToken: json['agoraToken'] as String? ?? '',
      uid: (json['uid'] as num?)?.toInt(),
    );
  }
}

/// Thrown when POST /call/request returns 409 — callee is on another call.
class CalleeBusyException implements Exception {
  const CalleeBusyException();
}