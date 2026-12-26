import 'dart:async';
import 'dart:io';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
// import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/storage/seen_msg_Storage.dart';
// import 'package:date_your_love/featured/call/provider/call_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/chat/screen/chat_screen.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/like/screen/like_screen.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/featured/online_users/screen/online_users_screen.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/screen/profile_screen.dart';
import 'package:date_your_love/featured/splash/provider/update_location_provider.dart';
import 'package:date_your_love/featured/swipe/model/match_model.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/screen/swipe_screen.dart';
import 'package:date_your_love/featured/swipe/widgets/match_sheet.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
// import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

class BottomNavScreen extends ConsumerStatefulWidget {
  const BottomNavScreen({super.key});

  @override
  ConsumerState<BottomNavScreen> createState() => _BottomNavScreenState();
}

class _BottomNavScreenState extends ConsumerState<BottomNavScreen>
    with WidgetsBindingObserver {
  static const _tabs = [
    (Icons.local_fire_department_rounded, 'Swipe'),
    (Icons.wifi_tethering_rounded, 'Online'),
    (Icons.favorite_rounded, 'Likes'),
    (Icons.chat_bubble_rounded, 'Chat'),
    (Icons.person_rounded, 'Profile'),
  ];

  bool _isLocationDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialLocation();
    });
  }

  void _checkInitialLocation() {
    if (!mounted) return;
    final currentStatus = ref.read(locationSyncProvider).value;
    if (_isMandatoryLocationFailure(currentStatus)) {
      _showLocationPromptDialog(currentStatus!, ref.read(isDarkModeProvider));
    } else if (currentStatus != LocationSyncStatus.success &&
        !ref.read(locationSyncProvider).isLoading) {
      ref.read(locationSyncProvider.notifier).syncCurrentLocation(force: true);
    }
  }

  bool _isMandatoryLocationFailure(LocationSyncStatus? status) {
    return status == LocationSyncStatus.permissionDenied ||
        status == LocationSyncStatus.permissionPermanentlyDenied ||
        status == LocationSyncStatus.serviceDisabled;
  }

  void _closeApp() {
    if (Platform.isAndroid) {
      SystemNavigator.pop();
    } else {
      exit(0);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(locationSyncProvider.notifier).recheckOnResume();
      final userId = LocalStorage.getUserId();
      if (userId != null && userId.isNotEmpty) {
        ref.read(socketServiceProvider).connect(userId);
        ref.read(onlineUsersSocketServiceProvider).connect(userId);
        ref.read(profileProvider.notifier).silentRefresh();
      }
    }
  }

  void _showLocationPromptDialog(LocationSyncStatus status, bool isDark) {
    if (_isLocationDialogOpen) return;
    _isLocationDialogOpen = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => PopScope(
        canPop: false,
        child: _LocationPromptDialog(
          isDark: isDark,
          status: status,
          onEnable: () async {
            switch (status) {
              case LocationSyncStatus.serviceDisabled:
                await Geolocator.openLocationSettings();
                break;
              case LocationSyncStatus.permissionPermanentlyDenied:
                await openAppSettings();
                break;
              case LocationSyncStatus.permissionDenied:
                Navigator.of(ctx).pop();
                _isLocationDialogOpen = false;
                await ref.read(locationSyncProvider.notifier).retry();
                break;
              case LocationSyncStatus.error:
              case LocationSyncStatus.success:
                Navigator.of(ctx).pop();
                _isLocationDialogOpen = false;
                break;
            }
          },
          onExitApp: _closeApp,
        ),
      ),
    ).then((_) {
      _isLocationDialogOpen = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final selected = ref.watch(bottomNavProvider);

    ref.watch(chatSocketConnectionProvider);
    ref.watch(presenceProvider);
    ref.watch(onlineUsersSocketConnectionProvider);
    final onlineUsersCount = ref.watch(onlineUsersProvider).count;
    // ref.watch(callProvider);

    final chatRoomsAsync = ref.watch(chatRoomsProvider);
    final unreadChatCount =
        chatRoomsAsync.value?.fold<int>(
          0,
          (sum, room) => sum + room.unreadCount,
        ) ??
        0;

    // ref.listen<CallUiState>(callProvider, (previous, next) {
    //   final wasIdle = previous == null || previous.phase == CallPhase.idle;
    //   if (wasIdle && next.phase == CallPhase.incomingRinging) {
    //     WidgetsBinding.instance.addPostFrameCallback((_) {
    //       if (context.mounted) context.push(AppRoutes.incomingCall);
    //     });
    //   }
    // });

    ref.listen<AsyncValue<List<MatchUser>>>(matchesProvider, (previous, next) {
      final matches = next.value;
      if (matches == null) return;

      if (!SeenMatchesStorage.isSessionInitialized()) {
        SeenMatchesStorage.seedExistingMatches(
          matches.map((m) => m.id.toString()),
        );
        return;
      }

      final unseen = matches
          .where((m) => !SeenMatchesStorage.hasBeenPresented(m.id.toString()))
          .toList();
      if (unseen.isEmpty) return;

      SeenMatchesStorage.markSeen(unseen.map((m) => m.id.toString()));

      final match = unseen.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          showMatchCelebrationSheet(
            context,
            matchedName: match.firstName,
            matchedImageUrl: match.avatarUrl,
          );
        }
      });
    });

    ref.listen<AsyncValue<LocationSyncStatus?>>(locationSyncProvider, (
      previous,
      next,
    ) {
      if (next.isLoading) return;
      final status = next.value;
      if (status == null) return;

      if (status == LocationSyncStatus.success) {
        if (_isLocationDialogOpen) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _isLocationDialogOpen) {
              Navigator.of(context, rootNavigator: true).pop();
              _isLocationDialogOpen = false;
            }
          });
        }
        if (previous?.value != LocationSyncStatus.success) {
          ref.read(swipeProvider.notifier).refreshDeck();
        }
        return;
      }

      if (!_isMandatoryLocationFailure(status)) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          if (_isLocationDialogOpen) {
            Navigator.of(context, rootNavigator: true).pop();
            _isLocationDialogOpen = false;
          }
          _showLocationPromptDialog(status, isDark);
        }
      });
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (selected != 0) {
          ref.read(bottomNavProvider.notifier).select(0);
          return;
        }
        final shouldExit = await showExitConfirmationDialog(context, isDark);
        if (shouldExit == true) {
          if (Platform.isAndroid) {
            SystemNavigator.pop();
          } else {
            exit(0);
          }
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bg(isDark),
        body: IndexedStack(
          index: selected,
          children: const [
            SwipeScreen(),
            OnlineUsersScreen(),
            LikesScreen(),
            ChatScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: _BottomNavBar(
          selected: selected,
          isDark: isDark,
          tabs: _tabs,
          onlineUsersCount: onlineUsersCount,
          unreadChatCount: unreadChatCount,
          onSelect: (i) {
            FocusManager.instance.primaryFocus?.unfocus();
            ref.read(bottomNavProvider.notifier).select(i);
            if (i == 1) {
              final onlineState = ref.read(onlineUsersProvider);
              if (!onlineState.isConnected || !onlineState.hasReceivedInitial) {
                ref.read(onlineUsersProvider.notifier).refresh();
              }
            }
            if (i == 2) {
              final likes = ref.read(likesProvider);
              if (likes.hasError || !likes.hasValue) {
                ref.read(likesProvider.notifier).refresh();
              } else {
                ref.read(likesProvider.notifier).silentRefresh();
              }
            }
            if (i == 3) {
              final rooms = ref.read(chatRoomsProvider);
              if (rooms.hasError || (!rooms.hasValue && !rooms.isLoading)) {
                ref.read(chatRoomsProvider.notifier).silentRefresh();
              }
              final matches = ref.read(matchesProvider);
              if (matches.hasError ||
                  (!matches.hasValue && !matches.isLoading)) {
                ref.read(matchesProvider.notifier).silentRefresh();
              }
            }
            if (i == 4) {
              final profile = ref.read(profileProvider);
              if (profile.hasError ||
                  (!profile.hasValue && !profile.isLoading)) {
                ref.read(profileProvider.notifier).silentRefresh();
              }
            }
          },
        ),
      ),
    );
  }
}

Future<bool?> showExitConfirmationDialog(BuildContext context, bool isDark) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border(isDark)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            AppSpacing.h18,
            AppText(
              title: 'Exit App?',
              fontFamily: AppFonts.urbanistBold,
              fontSize: 19,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h8,
            AppText(
              title:
                  'Aap kahi jaldi mein nahi hai na? 😉\nAapka match yahin wait kar raha hai!',
              textAlign: TextAlign.center,
              fontFamily: AppFonts.urbanistMed,
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.textHint(isDark),
            ),
            AppSpacing.h24,
            Row(
              children: [
                Expanded(
                  child: _DialogButton(
                    label: 'Stay',
                    isDark: isDark,
                    filled: false,
                    onTap: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                AppSpacing.w12,
                Expanded(
                  child: _DialogButton(
                    label: 'Exit',
                    isDark: isDark,
                    filled: true,
                    onTap: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _LocationPromptDialog extends StatelessWidget {
  final bool isDark;
  final LocationSyncStatus status;
  final VoidCallback onEnable;
  final VoidCallback onExitApp;

  const _LocationPromptDialog({
    required this.isDark,
    required this.status,
    required this.onEnable,
    required this.onExitApp,
  });

  String get _title {
    switch (status) {
      case LocationSyncStatus.serviceDisabled:
        return 'Turn on Location';
      case LocationSyncStatus.permissionPermanentlyDenied:
        return 'Location Permission Needed';
      case LocationSyncStatus.permissionDenied:
        return 'Location Access Needed';
      case LocationSyncStatus.error:
      case LocationSyncStatus.success:
        return 'Location Needed';
    }
  }

  String get _body {
    switch (status) {
      case LocationSyncStatus.serviceDisabled:
        return "Location is required to use this app. Please turn on your device's GPS to continue.";
      case LocationSyncStatus.permissionPermanentlyDenied:
        return "Location permission is mandatory. Please enable it from Settings to continue using the app.";
      case LocationSyncStatus.permissionDenied:
        return 'Location permission is mandatory to find matches nearby. Allow access to continue or exit the app.';
      case LocationSyncStatus.error:
      case LocationSyncStatus.success:
        return "We couldn't fetch your location. Please try again.";
    }
  }

  String get _buttonLabel {
    switch (status) {
      case LocationSyncStatus.serviceDisabled:
        return 'Turn On';
      case LocationSyncStatus.permissionPermanentlyDenied:
        return 'Open Settings';
      case LocationSyncStatus.permissionDenied:
        return 'Allow';
      case LocationSyncStatus.error:
      case LocationSyncStatus.success:
        return 'Retry';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border(isDark)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
            AppSpacing.h18,
            AppText(
              title: _title,
              fontFamily: AppFonts.urbanistBold,
              fontSize: 19,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h8,
            AppText(
              title: _body,
              textAlign: TextAlign.center,
              fontFamily: AppFonts.urbanistMed,
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.textHint(isDark),
            ),
            AppSpacing.h24,
            Row(
              children: [
                Expanded(
                  child: _DialogButton(
                    label: 'Exit App',
                    isDark: isDark,
                    filled: false,
                    onTap: onExitApp,
                  ),
                ),
                AppSpacing.w12,
                Expanded(
                  child: _DialogButton(
                    label: _buttonLabel,
                    isDark: isDark,
                    filled: true,
                    onTap: onEnable,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool filled;
  final VoidCallback onTap;

  const _DialogButton({
    required this.label,
    required this.isDark,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: filled ? AppColors.primaryGradient : null,
          color: filled ? null : AppColors.bg(isDark),
          borderRadius: AppRadius.circular,
          border: filled ? null : Border.all(color: AppColors.border(isDark)),
        ),
        child: AppText(
          title: label,
          fontFamily: AppFonts.urbanistBold,
          fontSize: 14,
          color: filled ? Colors.white : AppColors.textPrimary(isDark),
        ),
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  final int selected;
  final bool isDark;
  final List<(IconData, String)> tabs;
  final int onlineUsersCount;
  final int unreadChatCount;
  final ValueChanged<int> onSelect;

  const _BottomNavBar({
    required this.selected,
    required this.isDark,
    required this.tabs,
    required this.onlineUsersCount,
    required this.unreadChatCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final unselectedColor = isDark
        ? const Color(0xFFB8B8B8)
        : const Color(0xFF8C4A63);

    return Container(
      padding: EdgeInsets.only(
        top: 10,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        border: Border(
          top: BorderSide(
            color: AppColors.gold.withValues(alpha: isDark ? 0.22 : 0.30),
          ),
        ),
        boxShadow: [
          AppColors.softShadow(opacity: isDark ? 0.35 : 0.08, blur: 18),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (i) {
          final (icon, label) = tabs[i];
          final isSelected = i == selected;
          return GestureDetector(
            onTap: () => onSelect(i),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.10)
                    : AppColors.transparent,
                borderRadius: AppRadius.circular,
                border: isSelected
                    ? Border.all(color: AppColors.gold.withValues(alpha: 0.28))
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AnimatedScale(
                        scale: isSelected ? 1.22 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        child: ShaderMask(
                          shaderCallback: (bounds) => isSelected
                              ? AppColors.primaryGradient.createShader(bounds)
                              : LinearGradient(
                                  colors: [unselectedColor, unselectedColor],
                                ).createShader(bounds),
                          child: Icon(
                            icon,
                            size: AppSizes.iconMd,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (i == 1 && onlineUsersCount > 0)
                        _NavBadge(
                          count: onlineUsersCount,
                          color: const Color(0xFF22C55E),
                        ),
                      if (i == 3 && unreadChatCount > 0)
                        _NavBadge(
                          count: unreadChatCount,
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                  AppSpacing.h4,
                  AppText(
                    title: label,
                    fontFamily: isSelected
                        ? AppFonts.urbanistBold
                        : AppFonts.urbanistMed,
                    fontSize: 11,
                    color: isSelected ? AppColors.primary : unselectedColor,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavBadge extends StatelessWidget {
  final int count;
  final Color color;

  const _NavBadge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -4,
      right: -8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            height: 1.0,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
