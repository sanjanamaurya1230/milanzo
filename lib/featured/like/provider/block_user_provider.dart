import 'package:flutter_riverpod/flutter_riverpod.dart';

class BlockedUsersNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void add(String userId) => state = {...state, userId};

  void remove(String userId) => state = {...state}..remove(userId);
}

final blockedUsersProvider =
NotifierProvider<BlockedUsersNotifier, Set<String>>(BlockedUsersNotifier.new);

class ReportedUsersNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};

  void add(String userId) => state = {...state, userId};
}

final reportedUsersProvider =
NotifierProvider<ReportedUsersNotifier, Set<String>>(ReportedUsersNotifier.new);