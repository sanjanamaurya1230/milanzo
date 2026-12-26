import 'dart:async';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/online_users/model/online_user_model.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class OnlineUsersSocketService {
  io.Socket? _socket;
  String? _joinedUserId;
  bool _hasJoined = false;

  final _onlineUsersController =
      StreamController<OnlineUsersPayload>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  Stream<OnlineUsersPayload> get onlineUsers => _onlineUsersController.stream;
  Stream<bool> get connectionState => _connectionController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect(String userId) {
    if (_socket != null) {
      if (_socket!.connected) {
        if (_joinedUserId != userId || !_hasJoined) {
          _join(userId);
        }
        return;
      }
      _joinedUserId = userId;
      AppLogger.info('OnlineUsersSocket reconnecting for userId: $userId');
      _socket!.connect();
      return;
    }

    _joinedUserId = userId;
    final socketUrl = _deriveSocketBaseUrl();
    AppLogger.info(
      'OnlineUsersSocket connecting to $socketUrl for userId: $userId',
    );

    _socket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableReconnection()
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(10000)
          .disableAutoConnect()
          .build(),
    );

    _socket!
      ..onConnect((_) {
        final activeUserId = _joinedUserId ?? userId;
        AppLogger.info(
          'OnlineUsersSocket connected (id: ${_socket?.id}) for userId: $activeUserId',
        );
        _connectionController.add(true);
        _join(activeUserId);
      })
      ..onDisconnect((reason) {
        _hasJoined = false;
        AppLogger.warning('OnlineUsersSocket disconnected: $reason');
        _connectionController.add(false);
      })
      ..onConnectError((error) {
        _hasJoined = false;
        AppLogger.error('OnlineUsersSocket connect error', error);
        _connectionController.add(false);
      })
      ..onError((error) {
        AppLogger.error('OnlineUsersSocket error', error);
      })
      ..onReconnect((attempt) {
        AppLogger.info(
          'OnlineUsersSocket reconnected after attempt: $attempt',
        );
      })
      ..on('online_users', (data) {
        final map = _asMap(data);
        if (map.isEmpty) return;
        final payload = OnlineUsersPayload.fromMap(map);
        AppLogger.info(
          'OnlineUsersSocket received online_users (count: ${payload.count})',
        );
        _onlineUsersController.add(payload);
      })
      ..on('user_blocked', (data) {
        final map = _asMap(data);
        disconnect();
        AccountBlockService.instance.triggerForceLogout(payload: map);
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
        final success = map['success'] == true;
        _hasJoined = success;
        if (success) {
          AppLogger.info(
            'OnlineUsersSocket joined successfully for userId: $userId',
          );
          requestOnlineUsers(userId: userId);
        } else {
          AppLogger.warning(
            'OnlineUsersSocket join failed: ${map['message'] ?? res}',
          );
          if (AccountBlockService.isBlockedPayload(map)) {
            disconnect();
            AccountBlockService.instance.triggerForceLogout(payload: map);
          }
        }
      },
    );
  }

  void requestOnlineUsers({String? userId}) {
    if (_socket == null || !isConnected) {
      AppLogger.warning(
        'OnlineUsersSocket get_online_users skipped: socket not connected',
      );
      return;
    }

    final payload = (!_hasJoined && (userId ?? _joinedUserId) != null)
        ? {'userId': userId ?? _joinedUserId}
        : <String, dynamic>{};

    _socket!.emitWithAck(
      'get_online_users',
      payload,
      ack: (res) {
        final map = _asMap(res);
        if (map.isEmpty) return;
        if (map['success'] == true) {
          final parsed = OnlineUsersPayload.fromMap(map);
          AppLogger.info(
            'OnlineUsersSocket get_online_users ack (count: ${parsed.count})',
          );
          _onlineUsersController.add(parsed);
        } else {
          AppLogger.warning(
            'OnlineUsersSocket get_online_users error: ${map['message']}',
          );
          if (AccountBlockService.isBlockedPayload(map)) {
            disconnect();
            AccountBlockService.instance.triggerForceLogout(payload: map);
          }
        }
      },
    );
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
    if (_socket != null) {
      AppLogger.info('OnlineUsersSocket disconnecting');
    }
    _hasJoined = false;
    _socket?.clearListeners();
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _joinedUserId = null;
    _connectionController.add(false);
  }
}
