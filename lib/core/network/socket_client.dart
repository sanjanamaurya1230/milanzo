import 'dart:async';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/call/model/call_model.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketService {
  io.Socket? _socket;
  String? _joinedUserId;

  final _messageController = StreamController<ChatMessage>.broadcast();
  final _statusController = StreamController<Map<String, dynamic>>.broadcast();
  final _typingController = StreamController<Map<String, dynamic>>.broadcast();
  final _presenceController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _presenceSnapshotController = StreamController<dynamic>.broadcast();
  final _roomUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  final _incomingCallController =
      StreamController<IncomingCallPayload>.broadcast();
  final _callAcceptedController =
      StreamController<CallAcceptedPayload>.broadcast();
  final _callDeclinedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _callBusyController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _callEndedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _callMissedController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<ChatMessage> get messages => _messageController.stream;
  Stream<Map<String, dynamic>> get messageStatus => _statusController.stream;
  Stream<Map<String, dynamic>> get typing => _typingController.stream;
  Stream<Map<String, dynamic>> get presence => _presenceController.stream;
  Stream<dynamic> get presenceSnapshot => _presenceSnapshotController.stream;
  Stream<Map<String, dynamic>> get roomUpdates => _roomUpdateController.stream;
  Stream<bool> get connectionState => _connectionController.stream;

  Stream<IncomingCallPayload> get incomingCall =>
      _incomingCallController.stream;
  Stream<CallAcceptedPayload> get callAccepted =>
      _callAcceptedController.stream;
  Stream<Map<String, dynamic>> get callDeclined =>
      _callDeclinedController.stream;
  Stream<Map<String, dynamic>> get callBusy => _callBusyController.stream;
  Stream<Map<String, dynamic>> get callEnded => _callEndedController.stream;
  Stream<Map<String, dynamic>> get callMissed => _callMissedController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    if (_socket != null) {
      if (_socket!.connected) {
        if (_joinedUserId != userId) _join(userId);
        return;
      }
      _joinedUserId = userId;
      _socket!.connect();
      return;
    }

    _socket = io.io(
      _deriveSocketBaseUrl(),
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );

    _socket!
      ..onConnect((_) {
        _connectionController.add(true);
        _join(userId);
      })
      ..onDisconnect((_) => _connectionController.add(false))
      ..onConnectError((_) => _connectionController.add(false))
      ..on('message', (data) {
        final map = _asMap(data);
        if (map.isEmpty) return;
        try {
          _messageController.add(ChatMessage.fromJson(map));
        } catch (_) {}
      })
      ..on('message_status', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _statusController.add(map);
      })
      ..on('typing', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _typingController.add(map);
      })
      ..on('presence', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _presenceController.add(map);
      })
      ..on('presence_snapshot', (data) {
        if (data != null) _presenceSnapshotController.add(data);
      })
      ..on('user_blocked', (data) {
        final map = _asMap(data);
        disconnect();
        AccountBlockService.instance.triggerForceLogout(payload: map);
      })
      ..on('room_update', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _roomUpdateController.add(map);
      })
      ..on('incoming_call', (data) {
        final map = _asMap(data);
        if (map.isEmpty) return;
        try {
          _incomingCallController.add(IncomingCallPayload.fromJson(map));
        } catch (_) {}
      })
      ..on('call_accepted', (data) {
        final map = _asMap(data);
        if (map.isEmpty) return;
        try {
          _callAcceptedController.add(CallAcceptedPayload.fromJson(map));
        } catch (_) {}
      })
      ..on('call_declined', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _callDeclinedController.add(map);
      })
      ..on('call_busy', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _callBusyController.add(map);
      })
      ..on('call_ended', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _callEndedController.add(map);
      })
      ..on('call_missed', (data) {
        final map = _asMap(data);
        if (map.isNotEmpty) _callMissedController.add(map);
      });

    _socket!.connect();
  }

  void _join(String userId) {
    _joinedUserId = userId;
    _socket?.emitWithAck(
      'join',
      {'userId': userId},
      ack: (res) {
        final map = _asMap(res);
        if (map['success'] == false &&
            AccountBlockService.isBlockedPayload(map)) {
          disconnect();
          AccountBlockService.instance.triggerForceLogout(payload: map);
        }
      },
    );
  }

  void emitTyping({
    required String roomId,
    required int receiverId,
    required bool isTyping,
  }) {
    _socket?.emit('typing', {
      'roomId': roomId,
      'receiverId': receiverId,
      'isTyping': isTyping,
    });
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  String _deriveSocketBaseUrl() {
    var url = ApiEndpoints.baseUrl.trim();
    if (url.endsWith('/api/')) {
      url = url.substring(0, url.length - 5);
    } else if (url.endsWith('/api')) {
      url = url.substring(0, url.length - 4);
    } else if (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  void disconnect() {
    _socket?.clearListeners();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _joinedUserId = null;
    _connectionController.add(false);
  }
}
