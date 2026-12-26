import 'dart:async';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class ChatSocketService {
  io.Socket? _socket;
  int? _currentUserId;

  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _statusController = StreamController<Map<String, dynamic>>.broadcast();
  final _presenceController = StreamController<Map<String, dynamic>>.broadcast();
  final _typingController = StreamController<Map<String, dynamic>>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get onMessage => _messageController.stream;
  Stream<Map<String, dynamic>> get onMessageStatus => _statusController.stream;
  Stream<Map<String, dynamic>> get onPresence => _presenceController.stream;
  Stream<Map<String, dynamic>> get onTyping => _typingController.stream;
  Stream<bool> get onConnectionChange => _connectionController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect({required String baseUrl, required int userId, String? token}) {
    // agar same user already connected hai toh dobara connect mat karo
    if (_socket != null && _currentUserId == userId && isConnected) return;

    disconnect();
    _currentUserId = userId;

    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setExtraHeaders(token != null && token.isNotEmpty
          ? {'Authorization': 'Bearer $token'}
          : {})
          .setReconnectionAttempts(10)
          .setReconnectionDelay(2000)
          .build(),
    );

    _socket!
      ..onConnect((_) {
        _connectionController.add(true);
        _socket!.emit('join', {'userId': userId.toString()});
      })
      ..onDisconnect((_) => _connectionController.add(false))
      ..onConnectError((_) => _connectionController.add(false))
      ..onError((_) => _connectionController.add(false))
      ..on('message', (data) {
        if (data is Map) _messageController.add(Map<String, dynamic>.from(data));
      })
      ..on('message_status', (data) {
        if (data is Map) _statusController.add(Map<String, dynamic>.from(data));
      })
      ..on('presence', (data) {
        if (data is Map) _presenceController.add(Map<String, dynamic>.from(data));
      })
      ..on('typing', (data) {
        if (data is Map) _typingController.add(Map<String, dynamic>.from(data));
      })
      ..on('user_blocked', (data) {
        disconnect();
        AccountBlockService.instance.triggerForceLogout(payload: data);
      });

    _socket!.connect();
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

  /// Sends message over socket with ack. Throws if not connected or on timeout.
  Future<Map<String, dynamic>> sendMessage({
    required String roomId,
    required int receiverId,
    String? message,
    String? imageUrl,
  }) {
    final completer = Completer<Map<String, dynamic>>();

    if (_socket == null || !isConnected) {
      completer.completeError(Exception('Socket not connected'));
      return completer.future;
    }

    _socket!.emitWithAck(
      'chat_message',
      {
        'roomId': roomId,
        'receiverId': receiverId,
        'message': message,
        'imageUrl': imageUrl,
      },
      ack: (response) {
        if (!completer.isCompleted) {
          if (response is Map) {
            final map = Map<String, dynamic>.from(response);
            if (map['success'] == false &&
                AccountBlockService.isBlockedPayload(map)) {
              disconnect();
              AccountBlockService.instance.triggerForceLogout(payload: map);
            }
            completer.complete(map);
          } else {
            completer.completeError(Exception('Invalid ack response'));
          }
        }
      },
    );

    Future.delayed(const Duration(seconds: 10), () {
      if (!completer.isCompleted) {
        completer.completeError(Exception('Send message timed out'));
      }
    });

    return completer.future;
  }

  void disconnect() {
    _socket?.clearListeners();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _currentUserId = null;
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _statusController.close();
    _presenceController.close();
    _typingController.close();
    _connectionController.close();
  }
}