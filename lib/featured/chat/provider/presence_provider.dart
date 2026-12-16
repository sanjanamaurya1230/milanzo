import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PresenceNotifier extends Notifier<Map<int, bool>> {
  @override
  Map<int, bool> build() {
    final socketService = ref.read(socketServiceProvider);
    final sub = socketService.presence.listen((event) {
      final userId = int.tryParse(event['userId']?.toString() ?? '');
      final status = event['status'] as String?;
      if (userId == null || status == null) return;
      state = {...state, userId: status == 'online'};
    });
    ref.onDispose(sub.cancel);
    return {};
  }

  bool isOnline(int userId) => state[userId] ?? false;
  void seed(Map<int, bool> initial) {
    final merged = {...initial, ...state};
    state = merged;
  }
}

final presenceProvider = NotifierProvider<PresenceNotifier, Map<int, bool>>(
  PresenceNotifier.new,
);