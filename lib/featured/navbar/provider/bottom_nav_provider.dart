import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which bottom-nav tab is currently active.
/// 0 = Swipe, 1 = Explore, 2 = Likes, 3 = Chat, 4 = Profile.
class BottomNavNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final bottomNavProvider = NotifierProvider<BottomNavNotifier, int>(
  BottomNavNotifier.new,
);