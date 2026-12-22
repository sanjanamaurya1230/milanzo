import 'dart:async';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:date_your_love/featured/chat/model/chat_room_model.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/provider/current_chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/chat/repository/chat_repo.dart';
import 'package:date_your_love/featured/like/provider/block_user_provider.dart'; // 🔑 NEW
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:date_your_love/featured/chat/model/chat_room_model.dart'
    show ChatRoom, ChatRoomUser;

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(sl<ApiClient>());
});

class ChatRoomsNotifier extends AsyncNotifier<List<ChatRoom>> {
  @override
  Future<List<ChatRoom>> build() {
    final socketService = ref.read(socketServiceProvider);
    final messageSub = socketService.messages.listen(_onIncomingMessage);
    final roomUpdateSub = socketService.roomUpdates.listen((_) => silentRefresh());

    ref.onDispose(() {
      messageSub.cancel();
      roomUpdateSub.cancel();
    });

    return _fetch();
  }

  Future<List<ChatRoom>> _fetch() async {
    final repo = ref.read(chatRepositoryProvider);
    final response = await repo.fetchRooms();

    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    final previousById = {
      for (final r in (state.asData?.value ?? const <ChatRoom>[])) r.roomId: r,
    };

    final rooms = response.rooms.map((r) {
      final looksCorrupted = myId != 0 && r.otherUser.id == myId;
      if (!looksCorrupted) return r;
      final cached = previousById[r.roomId];
      if (cached == null) return r;
      return r.copyWith(otherUser: cached.otherUser, isBlocked: cached.isBlocked);
    }).toList();

    final seed = {
      for (final r in rooms) r.otherUser.id: r.isOnline,
    };
    ref.read(presenceProvider.notifier).seed(seed);

    final blockedNotifier = ref.read(blockedUsersProvider.notifier);
    for (final r in rooms) {
      final key = r.otherUser.id.toString();
      if (r.isBlocked) {
        blockedNotifier.add(key);
      } else {
        blockedNotifier.remove(key);
      }
    }

    return rooms;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> silentRefresh() async {
    final result = await AsyncValue.guard(_fetch);
    if (result.hasValue) {
      state = result;
    }
  }

  void updateBlockStatus(int otherUserId, bool isBlocked) {
    final current = state.asData?.value;
    if (current != null) {
      final updated = current.map((r) {
        if (r.otherUser.id != otherUserId) return r;
        return r.copyWith(isBlocked: isBlocked);
      }).toList();
      state = AsyncValue.data(updated);
    }

    final key = otherUserId.toString();
    if (isBlocked) {
      ref.read(blockedUsersProvider.notifier).add(key);
    } else {
      ref.read(blockedUsersProvider.notifier).remove(key);
    }
  }

  void updateReportStatus(int otherUserId, bool isReported) {
    final current = state.asData?.value;
    if (current == null) return;
    final updated = current.map((r) {
      if (r.otherUser.id != otherUserId) return r;
      return r.copyWith(isReported: isReported);
    }).toList();
    state = AsyncValue.data(updated);
  }

  void _onIncomingMessage(ChatMessage msg) {
    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    if (msg.senderId == myId) return;

    final current = state.asData?.value;
    if (current == null) {
      silentRefresh();
      return;
    }
    final idx = current.indexWhere((r) => r.roomId == msg.roomId);
    if (idx == -1) {
      silentRefresh();
      return;
    }

    final openRoomId = ref.read(currentOpenChatRoomIdProvider);
    final isOpen = openRoomId == msg.roomId;
    final room = current[idx];

    final preview = (msg.imageUrl != null && msg.imageUrl!.isNotEmpty)
        ? '📷 Photo'
        : (msg.message ?? '');

    final updatedRoom = room.copyWith(
      lastMessagePreview: preview,
      lastMessageAt: msg.createdAt ?? DateTime.now(),
      unreadCount: isOpen ? 0 : room.unreadCount + 1,
    );

    final newList = [
      updatedRoom,
      ...current.where((r) => r.roomId != msg.roomId),
    ];
    state = AsyncValue.data(newList);
  }

  void markSentMessage(String roomId, String preview) {
    final current = state.asData?.value;
    if (current == null) {
      silentRefresh();
      return;
    }
    final idx = current.indexWhere((r) => r.roomId == roomId);
    if (idx == -1) {
      silentRefresh();
      return;
    }
    final updatedRoom = current[idx].copyWith(
      lastMessagePreview: preview,
      lastMessageAt: DateTime.now(),
      unreadCount: 0,
    );
    final newList = [
      updatedRoom,
      ...current.where((r) => r.roomId != roomId),
    ];
    state = AsyncValue.data(newList);
  }

  void resetUnread(String roomId) {
    final current = state.asData?.value;
    if (current == null) return;
    final updated = current
        .map((r) => r.roomId == roomId ? r.copyWith(unreadCount: 0) : r)
        .toList();
    state = AsyncValue.data(updated);
  }
}

final chatRoomsProvider = AsyncNotifierProvider<ChatRoomsNotifier, List<ChatRoom>>(
  ChatRoomsNotifier.new,
);