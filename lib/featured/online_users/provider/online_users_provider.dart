import 'package:date_your_love/core/network/online_users_socket_client.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/featured/online_users/model/online_user_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final onlineUsersSocketServiceProvider =
    Provider<OnlineUsersSocketService>((ref) {
  final service = OnlineUsersSocketService();
  ref.onDispose(service.disconnect);
  return service;
});

final onlineUsersSocketConnectionProvider = Provider<void>((ref) {
  final userId = LocalStorage.getUserId();
  if (userId == null || userId.isEmpty) return;
  ref.read(onlineUsersSocketServiceProvider).connect(userId);
});

class OnlineUsersState {
  final int count;
  final List<OnlineUser> users;
  final bool isConnected;
  final bool hasReceivedInitial;

  const OnlineUsersState({
    this.count = 0,
    this.users = const [],
    this.isConnected = false,
    this.hasReceivedInitial = false,
  });

  OnlineUsersState copyWith({
    int? count,
    List<OnlineUser>? users,
    bool? isConnected,
    bool? hasReceivedInitial,
  }) {
    return OnlineUsersState(
      count: count ?? this.count,
      users: users ?? this.users,
      isConnected: isConnected ?? this.isConnected,
      hasReceivedInitial: hasReceivedInitial ?? this.hasReceivedInitial,
    );
  }
}

class OnlineUsersNotifier extends Notifier<OnlineUsersState> {
  @override
  OnlineUsersState build() {
    final socketService = ref.read(onlineUsersSocketServiceProvider);

    final usersSub = socketService.onlineUsers.listen((payload) {
      state = state.copyWith(
        count: payload.count,
        users: payload.users,
        isConnected: true,
        hasReceivedInitial: true,
      );
    });

    final connSub = socketService.connectionState.listen((connected) {
      state = state.copyWith(isConnected: connected);
    });

    ref.onDispose(() {
      usersSub.cancel();
      connSub.cancel();
    });

    return OnlineUsersState(isConnected: socketService.isConnected);
  }

  void refresh() {
    final socketService = ref.read(onlineUsersSocketServiceProvider);
    final userId = LocalStorage.getUserId();
    if (!socketService.isConnected && userId != null && userId.isNotEmpty) {
      socketService.connect(userId);
      return;
    }
    socketService.requestOnlineUsers(userId: userId);
  }
}

final onlineUsersProvider =
    NotifierProvider<OnlineUsersNotifier, OnlineUsersState>(
  OnlineUsersNotifier.new,
);
