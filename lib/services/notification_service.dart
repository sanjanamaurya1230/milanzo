import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background FCM message: ${message.messageId}');
}

enum AppNotificationType { chat, like, superlike, match, unknown }

class AppNotificationData {
  final AppNotificationType type;
  final String? roomId;
  final String? fromUserId;
  final String? fromUserName;
  final String? fromUserAvatar;
  final bool canReply;

  const AppNotificationData({
    required this.type,
    this.roomId,
    this.fromUserId,
    this.fromUserName,
    this.fromUserAvatar,
    this.canReply = true,
  });

  factory AppNotificationData.fromMap(Map<String, dynamic> data) {
    final rawType = (data['type'] ?? '').toString().toLowerCase();
    AppNotificationType type;
    switch (rawType) {
      case 'message':
      case 'chat':
        type = AppNotificationType.chat;
        break;
      case 'like':
        type = AppNotificationType.like;
        break;
      case 'superlike':
        type = AppNotificationType.superlike;
        break;
      case 'match':
        type = AppNotificationType.match;
        break;
      default:
        type = AppNotificationType.unknown;
    }

    final userId = data['fromUserId'] ?? data['participantId'];
    final userName = data['fromUserName'] ?? data['participantName'];
    final userAvatar = data['fromUserAvatar'] ?? data['participantAvatar'] ?? data['avatar'] ?? data['profileImage'];

    return AppNotificationData(
      type: type,
      roomId: data['roomId']?.toString(),
      fromUserId: userId?.toString(),
      fromUserName: userName?.toString(),
      fromUserAvatar: userAvatar?.toString(),
      canReply: data['canReply']?.toString() != 'false',
    );
  }
}

class NotificationService {
  static const String _channelId = 'date_your_love_default';
  static const String _channelName = 'Matches & Messages';
  static const String _channelDescription =
      'Notifications for new matches, messages, and likes';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  final StreamController<Map<String, dynamic>> onNotificationTap =
  StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> onForegroundMessage =
  StreamController<Map<String, dynamic>>.broadcast();

  bool _initialized = false;
  String? activeRoomId;

  Future<String?> init() async {
    if (_initialized) return getToken();
    _initialized = true;

    await _initLocalNotifications();
    await _requestPermission();

    FirebaseMessaging.onMessage.listen((message) {
      onForegroundMessage.add(message.data);
      _showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => onNotificationTap.add(message.data),
    );

    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      onNotificationTap.add(initialMessage.data);
    }

    return getToken();
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final decoded = jsonDecode(payload) as Map<String, dynamic>;
          onNotificationTap.add(decoded);
        } catch (e) {
          debugPrint('Failed to decode notification payload: $e');
        }
      },
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
    }
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('Notification permission: ${settings.authorizationStatus}');
  }

  void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    final roomId = message.data['roomId']?.toString();
    if (roomId != null && roomId.isNotEmpty && roomId == activeRoomId) {
      return;
    }

    final notificationId =
        (roomId != null && roomId.isNotEmpty) ? roomId.hashCode : notification.hashCode;

    _localNotifications.show(
      id: notificationId,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          icon: '@mipmap/ic_launcher',
          tag: (roomId != null && roomId.isNotEmpty) ? roomId : null,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  /// Clears tray notifications belonging to [roomId] (and optionally matching
  /// [senderName] for background FCM notifications) without touching other chats.
  Future<void> clearRoomNotifications(
    String roomId, {
    String? senderName,
  }) async {
    if (roomId.isEmpty) return;
    try {
      await _localNotifications.cancel(id: roomId.hashCode);
      await _localNotifications.cancel(id: roomId.hashCode, tag: roomId);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final active = await androidPlugin.getActiveNotifications();
        final normalizedSender = senderName?.trim().toLowerCase() ?? '';
        for (final n in active) {
          final id = n.id;
          if (id == null) continue;
          final matchesTag = n.tag == roomId;
          final matchesTitle = normalizedSender.isNotEmpty &&
              (n.title ?? '').toLowerCase().contains(normalizedSender);
          if (matchesTag || matchesTitle) {
            await _localNotifications.cancel(id: id, tag: n.tag);
          }
        }
      }
    } catch (e) {
      debugPrint('Failed to clear room notifications: $e');
    }
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Failed to fetch FCM token: $e');
      return null;
    }
  }

  Future<void> deleteToken() async {
    try {
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('Failed to delete FCM token: $e');
    }
  }

  Future<void> dispose() async {
    await onNotificationTap.close();
    await onForegroundMessage.close();
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final notificationTapStreamProvider =
StreamProvider<Map<String, dynamic>>((ref) {
  return ref.watch(notificationServiceProvider).onNotificationTap.stream;
});

final notificationForegroundStreamProvider =
StreamProvider<Map<String, dynamic>>((ref) {
  return ref.watch(notificationServiceProvider).onForegroundMessage.stream;
});

class FcmTokenNotifier extends AsyncNotifier<String?> {
  @override
  FutureOr<String?> build() => null;

  Future<void> initialize() async {
    state = const AsyncLoading();
    final service = ref.read(notificationServiceProvider);
    state = await AsyncValue.guard(() => service.init());
  }

  Future<void> clear() async {
    await ref.read(notificationServiceProvider).deleteToken();
    state = const AsyncData(null);
  }
}

final fcmTokenProvider = AsyncNotifierProvider<FcmTokenNotifier, String?>(
  FcmTokenNotifier.new,
);