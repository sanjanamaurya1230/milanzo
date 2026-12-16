import 'dart:ui';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/like/model/liked_user_model.dart';
import 'package:date_your_love/featured/like/provider/block_user_provider.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/swipe/provider/profile_action_provider.dart';
import 'package:date_your_love/featured/swipe/screen/profile_detail_screen.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/options_state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LikesScreen extends ConsumerWidget {
  const LikesScreen({super.key});

  void _handleTap(BuildContext context, LikedUser user, bool isSubscribed) {
    if (!isSubscribed) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(profile: user.toSwipeProfile()),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final gutter = context.screenWidth * 0.03;
    final likesAsync = ref.watch(likesProvider);
    final isSubscribed = likesAsync.value?.isPlanActive ?? false;
    final blockedIds = ref.watch(blockedUsersProvider);

    final showUnlockButton = likesAsync.maybeWhen(
      data: (result) => result.likedUsers.isNotEmpty && !result.isPlanActive,
      orElse: () => false,
    );

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: AppPadding.screen,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          title: 'Likes',
                          fontFamily: AppFonts.frauncesSemiBold,
                          fontSize: AppFontSize.title,
                          color: AppColors.textPrimary(isDark),
                        ),
                        AppSpacing.h6,
                        AppText(
                          title: likesAsync.maybeWhen(
                            data: (r) => '${r.likedUsers.length} people liked you',
                            orElse: () => '',
                          ),
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textSecondary(isDark),
                        ),
                        AppSpacing.h16,
                        Divider(color: AppColors.divider(isDark), height: 1),
                        AppSpacing.h16,
                      ],
                    ),
                  ),
                ),
                likesAsync.when(
                  loading: () => const SliverToBoxAdapter(child: OptionsLoadingView()),
                  error: (error, _) => SliverToBoxAdapter(
                    child: OptionsErrorView(
                      error: error,
                      onRetry: () => ref.invalidate(likesProvider),
                    ),
                  ),
                  data: (result) {
                    final likes = result.likedUsers;
                    if (likes.isEmpty) {
                      return const SliverToBoxAdapter(child: _EmptyLikes());
                    }
                    return SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 0, 20, showUnlockButton ? 120 : 24),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: gutter,
                          crossAxisSpacing: gutter,
                          childAspectRatio: 0.78,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _LikeCard(
                            user: likes[index],
                            isBlurred: !isSubscribed,
                            isBlockedByMe: blockedIds.contains(likes[index].id.toString()) || likes[index].isBlocked,
                            isBlockedByOther: likes[index].isBlockedByOther,
                            onTap: () => _handleTap(context, likes[index], isSubscribed),
                          ),
                          childCount: likes.length,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            if (showUnlockButton)
              Positioned(
                left: 20,
                right: 20,
                bottom: 16,
                child: Container(
                  height: AppSizes.buttonHeight + 2,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : AppColors.plum,
                    borderRadius: AppRadius.circular,
                    boxShadow: [AppColors.softShadow(opacity: 0.3, blur: 20)],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: AppRadius.circular,
                      onTap: () => showSubscriptionPromptSheet(context, isSuperlike: false),
                      child: Center(
                        child: AppText(
                          title: 'See Who Likes You',
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.lg,
                          color: isDark ? AppColors.plum : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLikes extends StatelessWidget {
  const _EmptyLikes();
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 60, bottom: 100),
      child: Column(
        children: [
          Icon(Icons.favorite_border_rounded, size: 48, color: AppColors.textHint(isDark)),
          AppSpacing.h16,
          AppText(
            title: 'No likes yet',
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
          ),
          AppSpacing.h4,
          AppText(
            title: 'Keep swiping — your likes will show up here.',
            textAlign: TextAlign.center,
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
          ),
        ],
      ),
    );
  }
}

class _LikeCard extends ConsumerStatefulWidget {
  final LikedUser user;
  final bool isBlurred;
  final bool isBlockedByMe;
  final bool isBlockedByOther;
  final VoidCallback onTap;
  const _LikeCard({
    required this.user,
    required this.isBlurred,
    required this.isBlockedByMe,
    required this.isBlockedByOther,
    required this.onTap,
  });

  @override
  ConsumerState<_LikeCard> createState() => _LikeCardState();
}

class _LikeCardState extends ConsumerState<_LikeCard> {
  bool _unblocking = false;

  Future<void> _handleUnblock() async {
    if (_unblocking) return;
    setState(() => _unblocking = true);
    final success = await ref
        .read(profileActionsProvider.notifier)
        .unblock(widget.user.id.toString());
    if (!mounted) return;

    if (success) {
      ref.read(blockedUsersProvider.notifier).remove(widget.user.id.toString());
      ref.invalidate(likesProvider);
      ref.read(chatRoomsProvider.notifier).silentRefresh();
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? "Couldn't unblock. Try again.")),
      );
    }
    if (mounted) setState(() => _unblocking = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = widget.user;
    final photoUrl = user.displayPhotoUrl;
    final isBlockedByMe = widget.isBlockedByMe || user.isBlocked;
    final isBlockedByOther = widget.isBlockedByOther || user.isBlockedByOther;
    final isBlockedAny = isBlockedByMe || isBlockedByOther;

    final presenceMap = ref.watch(presenceProvider);
    final isOnline = presenceMap[user.id] ?? user.isActive ?? false;

    return GestureDetector(
      onTap: isBlockedAny ? null : widget.onTap,
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photoUrl.isNotEmpty)
              Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(color: AppColors.shimmerBase(isDark)),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(color: AppColors.shimmerBase(isDark));
                },
              )
            else
              Container(color: AppColors.shimmerBase(isDark)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xCC000000)],
                  stops: [0.5, 1.0],
                ),
              ),
            ),
            if (widget.isBlurred && !isBlockedAny)
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: AppBlur.likeCard, sigmaY: AppBlur.likeCard),
                child: Container(color: Colors.black.withValues(alpha: 0.05)),
              ),
            if (isOnline && !isBlockedAny)
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: AppRadius.circular,
                    border: Border.all(
                      color: const Color(0xFF34D399).withValues(alpha: 0.6),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 7,
                        width: 7,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF34D399),
                        ),
                      ),
                      AppSpacing.w4,
                      const AppText(
                        title: 'Active now',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: 10,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            if (isBlockedAny)
              Container(color: Colors.black.withValues(alpha: 0.65)),
            if (isBlockedAny)
              Positioned.fill(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.block_rounded, color: Colors.white70, size: 26),
                      AppSpacing.h6,
                      const AppText(
                        title: 'Blocked',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.sm,
                        color: Colors.white,
                      ),
                      if (isBlockedByMe) ...[
                        AppSpacing.h10,
                        GestureDetector(
                          onTap: _handleUnblock,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: AppRadius.circular,
                            ),
                            child: _unblocking
                                ? const SizedBox(
                              height: 12,
                              width: 12,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.plum),
                            )
                                : const AppText(
                              title: 'Unblock',
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: AppFontSize.xs,
                              color: AppColors.plum,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (!isBlockedAny)
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (user.firstName.isNotEmpty)
                          Flexible(
                            child: AppText(
                              title: user.firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: AppFontSize.sm,
                              color: Colors.white,
                            ),
                          ),
                        if (user.age != null) ...[
                          AppSpacing.w4,
                          AppText(
                            title: '${user.age}',
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: AppFontSize.sm,
                            color: Colors.white70,
                          ),
                        ],
                      ],
                    ),
                    if (user.lookingFor.isNotEmpty) ...[
                      AppSpacing.h4,
                      Row(
                        children: [
                          const Icon(Icons.search_rounded, color: Colors.white70, size: AppSizes.iconXs),
                          AppSpacing.w4,
                          Expanded(
                            child: AppText(
                              title: user.lookingFor.join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: AppFontSize.xs,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (user.distanceLabel.isNotEmpty || isOnline) ...[
                      AppSpacing.h4,
                      Row(
                        children: [
                          if (user.distanceLabel.isNotEmpty) ...[
                            const Icon(Icons.location_on_outlined,
                                color: Colors.white70, size: AppSizes.iconXs),
                            AppSpacing.w4,
                            Flexible(
                              child: AppText(
                                title: user.distanceLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppFonts.urbanistMed,
                                fontSize: AppFontSize.xs,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                          if (isOnline) ...[
                            if (user.distanceLabel.isNotEmpty) AppSpacing.w6,
                            Container(
                              height: 7,
                              width: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF34D399),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  width: 1,
                                ),
                              ),
                            ),
                            AppSpacing.w4,
                            const AppText(
                              title: 'Active now',
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: AppFontSize.xs,
                              color: Color(0xFF34D399),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}