
import 'package:date_your_love/featured/call/model/video_call_log_model.dart';

class ChatMessage {
  final int id;
  final String roomId;
  final int senderId;
  final int receiverId;
  final String? message;
  final String? imageUrl;
  final String? audioUrl;
  final int? audioDuration;
  final bool isDelivered;
  final bool isSeen;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isSending;

  final bool failed;

  const ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.receiverId,
    this.message,
    this.imageUrl,
    this.audioUrl,
    this.audioDuration,
    this.isDelivered = false,
    this.isSeen = false,
    this.createdAt,
    this.updatedAt,
    this.isSending = false,
    this.failed = false,
  });


  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: _asInt(json['id']),
      roomId: (json['room_id'] ?? json['roomId'])?.toString() ?? '',
      senderId: _asInt(json['sender_id'] ?? json['senderId']),
      receiverId: _asInt(json['receiver_id'] ?? json['receiverId']),
      message: json['message']?.toString(),
      imageUrl: (json['image_url'] ?? json['imageUrl'])?.toString(),
      audioUrl: (json['audio_url'] ?? json['audioUrl'])?.toString(),
      audioDuration: _asNullableInt(
        json['audio_duration'] ?? json['audioDuration'],
      ),
      isDelivered: _asBool(json['is_delivered'] ?? json['isDelivered']),
      isSeen: _asBool(json['is_seen'] ?? json['isSeen']),
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
      updatedAt: _parseDate(json['updated_at'] ?? json['updatedAt']),
    );
  }

  ChatMessage copyWith({
    int? id,
    String? audioUrl,
    int? audioDuration,
    bool? isDelivered,
    bool? isSeen,
    bool? isSending,
    bool? failed,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      roomId: roomId,
      senderId: senderId,
      receiverId: receiverId,
      message: message,
      imageUrl: imageUrl,
      audioUrl: audioUrl ?? this.audioUrl,
      audioDuration: audioDuration ?? this.audioDuration,
      isDelivered: isDelivered ?? this.isDelivered,
      isSeen: isSeen ?? this.isSeen,
      createdAt: createdAt,
      updatedAt: updatedAt,
      isSending: isSending ?? this.isSending,
      failed: failed ?? this.failed,
    );
  }

  static int _asInt(dynamic v) => _asNullableInt(v) ?? 0;

  static int? _asNullableInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static bool _asBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == 'true' || s == '1' || s == 'yes';
    }
    return false;
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}

class ChatMessagesResponse {
  final String roomId;
  final bool canReply;
  final int page;
  final int limit;
  final int total;
  final List<ChatMessage> messages;
  final List<VideoCallLog> videoCalls;

  const ChatMessagesResponse({
    required this.roomId,
    required this.canReply,
    required this.page,
    required this.limit,
    required this.total,
    required this.messages,
    this.videoCalls = const [],
  });

  factory ChatMessagesResponse.fromJson(Map<String, dynamic> json) {
    final messagesJson = json['messages'] as List<dynamic>? ?? const [];
    final callsJson = json['videoCalls'] as List<dynamic>? ?? const [];
    return ChatMessagesResponse(
      roomId: json['roomId']?.toString() ?? '',
      canReply: json['canReply'] as bool? ?? true,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 30,
      total: (json['total'] as num?)?.toInt() ?? 0,
      messages: messagesJson
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList(),
      videoCalls: callsJson
          .map((e) => VideoCallLog.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SendMessageResult {
  final bool success;
  final int messageId;
  final bool delivered;
  final bool receiverHasPlan;

  const SendMessageResult({
    required this.success,
    required this.messageId,
    required this.delivered,
    required this.receiverHasPlan,
  });

  factory SendMessageResult.fromJson(Map<String, dynamic> json) {
    return SendMessageResult(
      success: json['success'] as bool? ?? false,
      messageId: (json['messageId'] as num?)?.toInt() ?? 0,
      delivered: json['delivered'] as bool? ?? false,
      receiverHasPlan: json['receiverHasPlan'] as bool? ?? true,
    );
  }
}