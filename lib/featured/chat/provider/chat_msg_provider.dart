import 'dart:async';
import 'dart:io';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/call/model/video_call_log_model.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/provider/current_chat_room_provider.dart';
import 'package:date_your_love/featured/chat/repository/chat_repo.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ChatSendResult { success, needsSubscription, error }

typedef ChatRoomKey = ({String roomId, int otherUserId});

class ChatMessagesState {
  final String roomId;
  final int otherUserId;
  final bool canReply;
  final List<ChatMessage> messages;
  final List<VideoCallLog> videoCalls;
  final bool hasMore;
  final int page;
  final bool isLoadingMore;

  const ChatMessagesState({
    required this.roomId,
    required this.otherUserId,
    this.canReply = true,
    this.messages = const [],
    this.videoCalls = const [],
    this.hasMore = true,
    this.page = 1,
    this.isLoadingMore = false,
  });

  ChatMessagesState copyWith({
    bool? canReply,
    List<ChatMessage>? messages,
    List<VideoCallLog>? videoCalls,
    bool? hasMore,
    int? page,
    bool? isLoadingMore,
  }) {
    return ChatMessagesState(
      roomId: roomId,
      otherUserId: otherUserId,
      canReply: canReply ?? this.canReply,
      messages: messages ?? this.messages,
      videoCalls: videoCalls ?? this.videoCalls,
      hasMore: hasMore ?? this.hasMore,
      page: page ?? this.page,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

final chatMessagesCacheProvider = Provider<Map<String, ChatMessagesState>>((ref) => {});

class ChatMessagesNotifier extends StateNotifier<AsyncValue<ChatMessagesState>> {
  final Ref ref;
  final String roomId;
  final int otherUserId;
  StreamSubscription<ChatMessage>? _messageSub;
  StreamSubscription<Map<String, dynamic>>? _statusSub;
  StreamSubscription<Map<String, dynamic>>? _roomUpdateSub;
  int _tempIdCounter = -1;
  final Map<int, String> _pendingStatusUpdates = {};
  late final NotificationService _notifService =
      ref.read(notificationServiceProvider);

  ChatMessagesNotifier(this.ref, this.roomId, this.otherUserId)
      : super(const AsyncValue.loading()) {
    _load();
    _listenSocket();
  }

  void _commit(ChatMessagesState newState) {
    state = AsyncValue.data(newState);
    ref.read(chatMessagesCacheProvider)[roomId] = newState;
  }

  Future<void> _load() async {
    if (roomId.isEmpty) {
      state = AsyncValue.data(
        ChatMessagesState(
          roomId: roomId,
          otherUserId: otherUserId,
          canReply: true,
          messages: const [],
          hasMore: false,
        ),
      );
      return;
    }

    final cached = ref.read(chatMessagesCacheProvider)[roomId];
    if (cached != null) {
      state = AsyncValue.data(cached);
    } else {
      state = const AsyncValue.loading();
    }

    try {
      final repo = ref.read(chatRepositoryProvider);
      final response = await repo.fetchMessages(roomId);
      final ascending = List<ChatMessage>.from(response.messages)
        ..sort((a, b) =>
            (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));

      _commit(ChatMessagesState(
        roomId: roomId,
        otherUserId: otherUserId,
        canReply: response.canReply,
        messages: ascending,
        videoCalls: response.videoCalls,
        page: response.page,
        hasMore: ascending.length >= response.limit,
      ));
      _markIncomingAsSeen(ascending);
      ref.read(chatRoomsProvider.notifier).resetUnread(roomId);
    } catch (e, st) {
      AppLogger.error('[ChatMessagesNotifier._load] Failed for room $roomId', e, st);
      if (cached == null) state = AsyncValue.error(e, st);
    }
  }

  void _listenSocket() {
    final socketService = ref.read(socketServiceProvider);
    _messageSub = socketService.messages
        .where((m) => m.roomId == roomId)
        .listen((incoming) {
      final isCurrentlyOpen = ref.read(currentOpenChatRoomIdProvider) == roomId;
      final msgWithSeen = (incoming.senderId == otherUserId && isCurrentlyOpen)
          ? incoming.copyWith(isSeen: true, isDelivered: true)
          : incoming;
      _addOrReplace(msgWithSeen);
      if (incoming.senderId == otherUserId) {
        _markSingleSeen(incoming.id);
      }
    });

    _statusSub = socketService.messageStatus
        .where((m) => m['roomId']?.toString() == roomId)
        .listen((update) {
      final rawId = update['messageId'] ?? update['id'];
      final id = int.tryParse(rawId?.toString() ?? '') ?? 0;
      final status = update['status'] as String?;
      if (id <= 0 || status == null) return;
      _applyStatus(id, status);
    });

    _roomUpdateSub = socketService.roomUpdates
        .where((e) => e['roomId']?.toString() == roomId)
        .listen((_) => _silentResync());
  }

  void _addOrReplace(ChatMessage incoming) {
    final current = state.asData?.value;
    if (current == null) return;

    final updated = [...current.messages];

    final idIdx = updated.indexWhere((m) => m.id == incoming.id);
    if (idIdx != -1) {
      final existing = updated[idIdx];
      updated[idIdx] = incoming.copyWith(
        isSending: false,
        audioDuration: incoming.audioDuration ?? existing.audioDuration,
      );
      _commit(current.copyWith(messages: updated));
      return;
    }

    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;

    if (incoming.senderId == myId) {
      final pendingIdx = updated.indexWhere((m) =>
      m.id < 0 &&
          m.isSending &&
          m.senderId == myId &&
          m.message == incoming.message &&
          m.imageUrl == incoming.imageUrl &&
          m.audioUrl == incoming.audioUrl
      );
      if (pendingIdx != -1) {
        updated[pendingIdx] = incoming.copyWith(isSending: false);
        _commit(current.copyWith(messages: updated));
        return;
      }
    }

    updated.add(incoming.copyWith(isSending: false));
    _commit(current.copyWith(messages: updated));
  }

  void _applyStatus(int messageId, String status) {
    final current = state.asData?.value;
    if (current == null) {
      _pendingStatusUpdates[messageId] = status;
      return;
    }

    final idx = current.messages.indexWhere((m) => m.id == messageId);
    if (idx == -1) {
      _pendingStatusUpdates[messageId] = status;
      return;
    }

    final updated = [...current.messages];
    final m = updated[idx];
    updated[idx] = m.copyWith(
      isDelivered: status == 'delivered' ? true : m.isDelivered,
      isSeen: status == 'seen' ? true : m.isSeen,
      isSending: false,
    );
    _commit(current.copyWith(messages: updated));
  }

  Future<void> _silentResync() async {
    final before = state.asData?.value;
    if (before == null) return;
    try {
      final repo = ref.read(chatRepositoryProvider);
      final response = await repo.fetchMessages(
        roomId,
        page: 1,
        limit: before.messages.length < 30 ? 30 : before.messages.length,
      );

      final latest = state.asData?.value ?? before;

      final byId = {for (final m in response.messages) m.id: m};
      final merged = latest.messages.map((m) {
        final fresh = byId[m.id];
        if (fresh == null) return m; // leave pending/temp rows untouched
        return m.copyWith(
          audioDuration: fresh.audioDuration ?? m.audioDuration,
          isDelivered: fresh.isDelivered,
          isSeen: fresh.isSeen,
          isSending: false,
        );
      }).toList();

      _commit(latest.copyWith(messages: merged, videoCalls: response.videoCalls));
    } catch (_) {}
  }

  Future<void> refreshVideoCalls() => _silentResync();

  Future<void> loadMore() async {
    final current = state.asData?.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    _commit(current.copyWith(isLoadingMore: true));
    try {
      final repo = ref.read(chatRepositoryProvider);
      final nextPage = current.page + 1;
      final response = await repo.fetchMessages(roomId, page: nextPage);
      final older = List<ChatMessage>.from(response.messages)
        ..sort((a, b) =>
            (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0)));
      final afterLoad = state.asData?.value ?? current;
      _commit(afterLoad.copyWith(
        messages: [...older, ...afterLoad.messages],
        page: nextPage,
        isLoadingMore: false,
        hasMore: older.length >= response.limit,
      ));
    } catch (_) {
      final c = state.asData?.value;
      if (c != null) _commit(c.copyWith(isLoadingMore: false));
    }
  }

  Future<ChatSendResult> sendMessage({String? text, String? imageUrl}) async {
    final current = state.asData?.value;
    if (current == null) return ChatSendResult.error;
    final trimmed = text?.trim();
    if ((trimmed == null || trimmed.isEmpty) &&
        (imageUrl == null || imageUrl.isEmpty)) {
      return ChatSendResult.error;
    }

    final tempId = _tempIdCounter--;
    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    final optimistic = ChatMessage(
      id: tempId,
      roomId: roomId,
      senderId: myId,
      receiverId: otherUserId,
      message: trimmed,
      imageUrl: imageUrl,
      isDelivered: false,
      isSeen: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSending: true,
      failed: false,
    );

    _commit(current.copyWith(messages: [...current.messages, optimistic]));

    try {
      final repo = ref.read(chatRepositoryProvider);
      final result = await repo.sendMessage(
        roomId: roomId.isEmpty ? null : roomId,
        receiverId: otherUserId,
        message: trimmed,
        imageUrl: imageUrl,
      );

      final pendingStatus = _pendingStatusUpdates.remove(result.messageId);

      final afterSend = state.asData?.value;
      if (afterSend != null) {
        final replaced = afterSend.messages.map((m) {
          if (m.id != tempId) return m;
          return m.copyWith(
            id: result.messageId,
            isSending: false,
            isDelivered: result.delivered || pendingStatus != null,
            isSeen: pendingStatus == 'seen',
            failed: false,
          );
        }).toList();
        _commit(afterSend.copyWith(messages: replaced));
      }

      ref.read(profileProvider.notifier).decrementFreeMessages();
      final preview =
          (imageUrl != null && imageUrl.isNotEmpty) ? '📷 Photo' : (trimmed ?? '');
      ref.read(chatRoomsProvider.notifier).markSentMessage(roomId, preview);
      return ChatSendResult.success;
    } on ChatSendForbiddenException {
      ref.read(profileProvider.notifier).markFreeMessagesExhausted();
      _markFailed(tempId);
      return ChatSendResult.needsSubscription;
    } catch (_) {
      _markFailed(tempId);
      return ChatSendResult.error;
    }
  }

  Future<ChatSendResult> sendVoiceMessage({
    required File file,
    required int durationSeconds,
  }) async {
    final current = state.asData?.value;
    if (current == null) return ChatSendResult.error;

    final tempId = _tempIdCounter--;
    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    final optimistic = ChatMessage(
      id: tempId,
      roomId: roomId,
      senderId: myId,
      receiverId: otherUserId,
      audioUrl: file.path,
      audioDuration: durationSeconds,
      isDelivered: false,
      isSeen: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSending: true,
      failed: false,
    );

    _commit(current.copyWith(messages: [...current.messages, optimistic]));

    try {
      final repo = ref.read(chatRepositoryProvider);
      final uploadedUrl = await repo.uploadAudio(file);
      if (uploadedUrl.isEmpty) {
        _markFailed(tempId);
        return ChatSendResult.error;
      }

      final result = await repo.sendMessage(
        roomId: roomId.isEmpty ? null : roomId,
        receiverId: otherUserId,
        audioUrl: uploadedUrl,
        audioDuration: durationSeconds,
      );

      final pendingStatus = _pendingStatusUpdates.remove(result.messageId);

      final afterSend = state.asData?.value;
      if (afterSend != null) {
        final replaced = afterSend.messages.map((m) {
          if (m.id != tempId) return m;
          return m.copyWith(
            id: result.messageId,
            audioUrl: uploadedUrl,
            audioDuration: durationSeconds,
            isSending: false,
            isDelivered: result.delivered || pendingStatus != null,
            isSeen: pendingStatus == 'seen',
            failed: false,
          );
        }).toList();
        _commit(afterSend.copyWith(messages: replaced));
      }

      ref.read(profileProvider.notifier).decrementFreeMessages();
      ref
          .read(chatRoomsProvider.notifier)
          .markSentMessage(roomId, '🎤 Voice message');
      return ChatSendResult.success;
    } on ChatSendForbiddenException {
      ref.read(profileProvider.notifier).markFreeMessagesExhausted();
      _markFailed(tempId);
      return ChatSendResult.needsSubscription;
    } catch (_) {
      _markFailed(tempId);
      return ChatSendResult.error;
    }
  }

  void _markFailed(int tempId) {
    final afterFail = state.asData?.value;
    if (afterFail == null) return;
    final marked = afterFail.messages.map((m) {
      if (m.id != tempId) return m;
      return m.copyWith(isSending: false, failed: true);
    }).toList();
    _commit(afterFail.copyWith(messages: marked));
  }

  void _markIncomingAsSeen(List<ChatMessage> messages) {
    final repo = ref.read(chatRepositoryProvider);
    var markedAny = false;
    for (final m in messages) {
      if (m.senderId == otherUserId && !m.isSeen && m.id > 0) {
        repo.markSeen(m.id).catchError((_) {});
        markedAny = true;
      }
    }
    if (markedAny && roomId.isNotEmpty) {
      _notifService.clearRoomNotifications(roomId);
    }
  }

  void _markSingleSeen(int messageId) {
    if (messageId <= 0) return;
    ref.read(chatRepositoryProvider).markSeen(messageId).catchError((_) {});
    if (roomId.isNotEmpty) {
      _notifService.clearRoomNotifications(roomId);
    }
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _statusSub?.cancel();
    _roomUpdateSub?.cancel();
    _pendingStatusUpdates.clear();
    super.dispose();
  }
}

final chatMessagesProvider = StateNotifierProvider.autoDispose
    .family<ChatMessagesNotifier, AsyncValue<ChatMessagesState>, ChatRoomKey>(
        (ref, key) {
      return ChatMessagesNotifier(ref, key.roomId, key.otherUserId);
    });