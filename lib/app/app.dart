import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/app/app_theme.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/network_checker_service.dart';
import 'package:date_your_love/core/routes/app_router.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/session_reset.dart';
import 'package:date_your_love/core/widgets/force_update_overlay.dart';
import 'package:date_your_love/core/widgets/maintenance_overlay.dart';
import 'package:date_your_love/core/widgets/network_issue_overlay.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/screen/chat_room_screen.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart'; // ChatRoomUser lives here — adjust if different
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/services/in_app_update_service.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AccountBlockService.instance.registerForceLogoutHandler(_handleForceLogout);
  }

  @override
  void dispose() {
    AccountBlockService.instance.unregisterForceLogoutHandler();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _handleForceLogout(String message, String? reason) async {
    ref.read(socketServiceProvider).disconnect();
    ref.read(onlineUsersSocketServiceProvider).disconnect();
    sl<ApiClient>().clearAuthToken();
    await LocalStorage.clear();

    if (!mounted) return;
    invalidateUserScopedProviders(ref);
    ref.read(routerProvider).go(AppRoutes.login);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navContext = sl<GlobalKey<NavigatorState>>().currentContext;
      if (navContext != null && navContext.mounted) {
        AccountBlockService.showBlockedDialog(
          navContext,
          message: message,
          reason: reason,
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(networkStatusProvider.notifier).checkNow(silent: true);
      if (ref.read(inAppUpdateProvider).isUpdateRequired) {
        ref.read(inAppUpdateProvider.notifier).checkForForceUpdate();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    final isDark = ref.watch(isDarkModeProvider);

    // Ensure global network checker & Play Store update checker are active from startup.
    ref.watch(networkStatusProvider);
    ref.watch(inAppUpdateProvider);

    ref.listen(notificationTapStreamProvider, (previous, next) {
      next.whenData((data) {
        ref.read(profileProvider.notifier).silentRefresh();
        _handleNotificationTap(ref, router, data);
      });
    });

    ref.listen(notificationForegroundStreamProvider, (previous, next) {
      next.whenData((_) {
        ref.read(profileProvider.notifier).silentRefresh();
      });
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: AppColors.surface(isDark),
        systemNavigationBarDividerColor: AppColors.surface(isDark),
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: MaterialApp.router(
          title: 'Milanzo',
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          locale: locale,
          builder: (context, child) {
            return Stack(
              children: [
                ?child,
                const NetworkIssueOverlay(),
                const MaintenanceOverlay(),
                const ForceUpdateOverlay(),
              ],
            );
          },
        ),
      ),
    );
  }

  void _handleNotificationTap(
    WidgetRef ref,
    GoRouter router,
    Map<String, dynamic> data,
  ) {
    final notif = AppNotificationData.fromMap(data);

    switch (notif.type) {
      case AppNotificationType.chat:
        if (notif.roomId == null || notif.fromUserId == null) return;

        List<String> photos = [];
        if (notif.fromUserAvatar != null) {
          // If it's already a list, use it; otherwise wrap in a list
          if (notif.fromUserAvatar is List) {
            photos = (notif.fromUserAvatar as List)
                .map((e) => e.toString())
                .toList();
          } else {
            photos = [notif.fromUserAvatar!];
          }
        }

        final otherUser = ChatRoomUser(
          id: int.tryParse(notif.fromUserId!) ?? 0,
          firstName: notif.fromUserName ?? '',
          photos: photos,
        );
        router.push(
          AppRoutes.chatRoom,
          extra: ChatRoomRouteArgs(
            roomId: notif.roomId!,
            otherUser: otherUser,
            canReply: notif.canReply,
          ),
        );
        break;

      case AppNotificationType.like:
      case AppNotificationType.superlike:
        ref.invalidate(likesProvider);
        router.go(AppRoutes.bottomNav);
        ref.read(bottomNavProvider.notifier).select(2);
        break;

      case AppNotificationType.match:
        ref.invalidate(matchesProvider);
        router.go(AppRoutes.bottomNav);
        ref.read(bottomNavProvider.notifier).select(1);
        break;

      case AppNotificationType.unknown:
        break;
    }
  }
}
