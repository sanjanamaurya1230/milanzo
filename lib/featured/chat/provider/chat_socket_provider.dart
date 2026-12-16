import 'package:date_your_love/core/network/socket_client.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService();
  ref.onDispose(service.disconnect);
  return service;
});

final chatSocketConnectionProvider = Provider<void>((ref) {
  final userId = LocalStorage.getUserId();
  if (userId == null || userId.isEmpty) return;
  ref.read(socketServiceProvider).connect(userId);
});