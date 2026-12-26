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
    final snapshotSub = socketService.presenceSnapshot.listen(
      _applySnapshot,
    );
    ref.onDispose(() {
      sub.cancel();
      snapshotSub.cancel();
    });
    return {};
  }

  void _applySnapshot(dynamic data) {
    final updates = <int, bool>{};

    void parseList(List<dynamic> list) {
      for (final item in list) {
        if (item is Map) {
          final id = int.tryParse(
            (item['userId'] ?? item['user_id'] ?? item['id'])?.toString() ?? '',
          );
          if (id == null) continue;
          final isOnline =
              item['isOnline'] == true ||
              item['is_online'] == true ||
              item['status'] == 'online' ||
              (item['status'] == null &&
                  item['isOnline'] == null &&
                  item['is_online'] == null);
          updates[id] = isOnline;
        } else {
          final id = int.tryParse(item.toString());
          if (id != null) {
            updates[id] = true;
          }
        }
      }
    }

    if (data is List) {
      parseList(data);
    } else if (data is Map) {
      final nestedList =
          data['onlineUserIds'] ??
          data['userIds'] ??
          data['users'] ??
          data['onlineUsers'];
      if (nestedList is List) {
        parseList(nestedList);
      } else {
        data.forEach((key, value) {
          final id = int.tryParse(key.toString());
          if (id == null) return;
          if (value is bool) {
            updates[id] = value;
          } else if (value is String) {
            updates[id] = value == 'online' || value == 'true';
          }
        });
      }
    }

    if (updates.isNotEmpty) {
      state = {...state, ...updates};
    }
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