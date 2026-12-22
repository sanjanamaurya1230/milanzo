import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/featured/auth/provider/auth_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/provider/current_chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/splash/provider/update_location_provider.dart';
import 'package:date_your_love/featured/swipe/provider/banner_provider.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';

void invalidateUserScopedProviders(dynamic ref, {bool includeAuth = true}) {
  ref.read(currentOpenChatRoomIdProvider.notifier).state = null;
  if (includeAuth) {
    ref.invalidate(sendOtpProvider);
    ref.invalidate(verifyOtpProvider);
  }
  ref.invalidate(activeSubscriptionProvider);
  ref.invalidate(locationSyncProvider);
  ref.invalidate(profileProvider);
  ref.invalidate(likesProvider);
  ref.invalidate(swipeProvider);
  ref.invalidate(editProfileProvider);
  ref.invalidate(matchesProvider);
  ref.invalidate(activeBannerProvider);
  ref.invalidate(plansProvider);
  ref.invalidate(chatRoomsProvider);
  ref.invalidate(presenceProvider);
  ref.invalidate(chatSocketConnectionProvider);
  ref.invalidate(onlineUsersProvider);
  ref.invalidate(onlineUsersSocketConnectionProvider);
  ref.read(bottomNavProvider.notifier).select(0);
  final userId = LocalStorage.getUserId();
  if (userId != null && userId.isNotEmpty) {
    ref.read(socketServiceProvider).connect(userId);
    ref.read(onlineUsersSocketServiceProvider).connect(userId);
  }
}
