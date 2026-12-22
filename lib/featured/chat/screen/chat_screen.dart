import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/featured/chat/provider/chat_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/chat/screen/chat_room_screen.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/swipe/model/match_model.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final chatSearchQueryProvider = StateProvider<String>((ref) => '');

class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final uiState = ref.watch(chatProvider);
    final glowSize = context.screenWidth * 0.65;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.duskGradient
                  : AppColors.splashGradient,
            ),
          ),
          Positioned(
            top: -glowSize * 0.35,
            right: -glowSize * 0.28,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.goldLight.withValues(alpha: isDark ? 0.08 : 0.24),
            ),
          ),
          Positioned(
            bottom: -glowSize * 0.3,
            left: -glowSize * 0.3,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.primaryLight.withValues(
                alpha: isDark ? 0.12 : 0.18,
              ),
            ),
          ),
          SafeArea(
            child: uiState.hasSeenSafetyTips
                ? const _ChatListView()
                : _SafetyTipsView(
                    isDark: isDark,
                    tipIndex: uiState.safetyTipIndex,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SafetyTipsView extends ConsumerWidget {
  final bool isDark;
  final int tipIndex;

  const _SafetyTipsView({required this.isDark, required this.tipIndex});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tips = AppStrings.safetyTips;
    final tip = tips[tipIndex];
    final isLastTip = tipIndex == tips.length - 1;

    return Container(
      width: double.infinity,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AnimatedSwitcher(
        duration: AppDurations.fast,
        child: Container(
          key: ValueKey(tipIndex),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: AppRadius.card,
            border: Border.all(
              color: AppColors.gold.withValues(alpha: isDark ? 0.24 : 0.35),
            ),
            boxShadow: [
              AppColors.softShadow(opacity: isDark ? 0.4 : 0.12, blur: 24),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.shield_rounded, color: AppColors.primary, size: 20),
                  AppSpacing.w8,
                  AppText(
                    title: AppStrings.safetyTipsHeader,
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
                  ),
                ],
              ),
              AppSpacing.h20,
              _TipIllustration(icon: tip.icon, isDark: isDark),
              AppSpacing.h20,
              _TipSection(heading: tip.heading1, body: tip.body1, isDark: isDark),
              AppSpacing.h16,
              _TipSection(heading: tip.heading2, body: tip.body2, isDark: isDark),
              AppSpacing.h20,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(tips.length, (i) {
                  final isActive = i == tipIndex;
                  return AnimatedContainer(
                    duration: AppDurations.fast,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: isActive ? 18 : 6,
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.primary : AppColors.divider(isDark),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
              AppSpacing.h20,
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () =>
                      ref.read(chatProvider.notifier).nextSafetyTip(tips.length),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.textPrimary(isDark),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
                    elevation: 0,
                  ),
                  child: AppText(
                    title: isLastTip
                        ? AppStrings.safetyTipsDoneLabel
                        : AppStrings.safetyTipsNextLabel,
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.bg(isDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipIllustration extends StatelessWidget {
  final SafetyTipIcon icon;
  final bool isDark;

  const _TipIllustration({required this.icon, required this.isDark});

  IconData get _iconData {
    switch (icon) {
      case SafetyTipIcon.money:
        return Icons.credit_card_rounded;
      case SafetyTipIcon.phone:
        return Icons.smartphone_rounded;
      case SafetyTipIcon.verified:
        return Icons.verified_user_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.lg,
      ),
      child: Icon(_iconData, size: 56, color: AppColors.primary),
    );
  }
}

class _TipSection extends StatelessWidget {
  final String heading;
  final String body;
  final bool isDark;

  const _TipSection({required this.heading, required this.body, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          title: heading,
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.md,
          color: AppColors.textPrimary(isDark),
        ),
        AppSpacing.h4,
        AppText(
          title: body,
          fontFamily: AppFonts.urbanistReg,
          fontSize: AppFontSize.sm,
          color: AppColors.textSecondary(isDark),
        ),
      ],
    );
  }
}

class _ChatListView extends ConsumerWidget {
  const _ChatListView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final matchesAsync = ref.watch(matchesProvider);
    final query = ref.watch(chatSearchQueryProvider).trim().toLowerCase();
    final roomCount = roomsAsync.value?.length ?? 0;
    final myProfile = ref.watch(profileProvider).value;
    final hasActivePlan = myProfile?.isActivePlan == true;
    final freeRemaining = myProfile?.freeMessagesRemaining ?? 0;
    final canMessage = hasActivePlan || freeRemaining > 0;

    final matchPhotoById = <int, String?>{
      for (final m in matchesAsync.value ?? const []) m.id: m.avatarUrl,
    };

    final allRooms = roomsAsync.value ?? const [];
    final filteredRooms = query.isEmpty
        ? allRooms
        : allRooms
        .where((r) => r.otherUser.firstName.toLowerCase().contains(query))
        .toList();

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(chatRoomsProvider.notifier).refresh();
        await ref.read(matchesProvider.notifier).refresh();
      },
      child: ListView(
        shrinkWrap: true,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Padding(
            padding: AppPadding.screen,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppText(
                  title: AppStrings.chatTitle,
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.title,
                  color: AppColors.textPrimary(isDark),
                ),
                MilanzoEmblemBadge(
                  size: (context.screenWidth * 0.11).clamp(38.0, 46.0),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppPadding.horizontal,
            child: SizedBox(
              width: double.infinity,
              child: AppTextField(
                hintText: AppStrings.searchMatchesLabel(roomCount),
                autofocus: false,
                onChanged: (value) =>
                ref.read(chatSearchQueryProvider.notifier).state = value,
                prefixIcon: Icons.search,
              ),
            ),
          ),
          if (!hasActivePlan) ...[
            AppSpacing.h12,
            Padding(
              padding: AppPadding.horizontal,
              child: _FreeMessagesBanner(
                isDark: isDark,
                freeRemaining: freeRemaining,
                onUpgrade: () => showSubscriptionPromptSheet(
                  context,
                  isSuperlike: false,
                ),
              ),
            ),
          ],
          AppSpacing.h16,
          Container(
            height: 1,
            margin: AppPadding.horizontal,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.45),
                  AppColors.primary.withValues(alpha: 0.20),
                  AppColors.transparent,
                ],
              ),
            ),
          ),
          if (matchesAsync.isLoading ||
              (matchesAsync.value?.isNotEmpty ?? false) ||
              matchesAsync.hasError) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppText(
                  title: AppStrings.newMatchesLabel,
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
            SizedBox(
              height: context.screenHeight * 0.19,
              child: matchesAsync.when(
                loading: () => const Center(
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                error: (error, _) => Center(
                  child: !canMessage
                      ? AppText(
                          title: AppStrings.chatMatchesLockedHint,
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textSecondary(isDark),
                        )
                      : TextButton(
                          onPressed: () =>
                              ref.read(matchesProvider.notifier).refresh(),
                          child: const AppText(
                            title: 'Couldn\'t load matches — tap to retry',
                          ),
                        ),
                ),
                data: (matches) => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: matches.length,
                  separatorBuilder: (_, _) => AppSpacing.w12,
                  itemBuilder: (context, index) {
                    return _NewMatchCard(match: matches[index], isDark: isDark);
                  },
                ),
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            child: roomsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => !canMessage
                  ? _ChatLockedView(isDark: isDark)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: TextButton(
                          onPressed: () =>
                              ref.read(chatRoomsProvider.notifier).refresh(),
                          child: const Text(
                            'Couldn\'t load chats — tap to retry',
                          ),
                        ),
                      ),
                    ),
              data: (_) {
                if (allRooms.isEmpty) return _EmptyMatches(isDark: isDark);
                if (filteredRooms.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: AppText(
                        title: 'No chats match "$query"',
                        fontFamily: AppFonts.urbanistMed,
                        fontSize: AppFontSize.sm,
                        color: AppColors.textHint(isDark),
                      ),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        title: AppStrings.messagesLabel,
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.md,
                        color: AppColors.textPrimary(isDark),
                      ),
                      AppSpacing.h12,
                      ...filteredRooms.map(
                            (room) => _RoomTile(
                          room: room,
                          isDark: isDark,
                          fallbackPhotoUrl:
                          room.otherUser.avatarUrl ?? matchPhotoById[room.otherUser.id],
                          onTap: () => _openChatRoom(context, room),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openChatRoom(BuildContext context, ChatRoom room) {
    context.push(
      AppRoutes.chatRoom,
      extra: ChatRoomRouteArgs(
        roomId: room.roomId,
        otherUser: room.otherUser,
        canReply: room.canReply,
      ),
    );
  }
}

class _FreeMessagesBanner extends StatelessWidget {
  final bool isDark;
  final int freeRemaining;
  final VoidCallback onUpgrade;

  const _FreeMessagesBanner({
    required this.isDark,
    required this.freeRemaining,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final hasLeft = freeRemaining > 0;
    final accent = hasLeft ? AppColors.primary : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            hasLeft ? Icons.bolt_rounded : Icons.lock_outline_rounded,
            size: 18,
            color: accent,
          ),
          AppSpacing.w8,
          Expanded(
            child: AppText(
              title: hasLeft
                  ? '$freeRemaining free message${freeRemaining == 1 ? '' : 's'} left — message anyone directly!'
                  : '0 free messages left — Buy a plan to continue chatting',
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.xs,
              color: AppColors.textPrimary(isDark),
            ),
          ),
          AppSpacing.w8,
          GestureDetector(
            onTap: onUpgrade,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: AppRadius.circular,
              ),
              child: AppText(
                title: hasLeft ? 'Upgrade' : 'Buy Plan',
                fontFamily: AppFonts.urbanistBold,
                fontSize: 11,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatLockedView extends StatelessWidget {
  final bool isDark;
  const _ChatLockedView({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final w = context.screenWidth;
    final iconBox = (w * 0.17).clamp(58.0, 72.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.08, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: iconBox,
            height: iconBox,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.10),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.45),
              ),
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.primary,
              size: AppSizes.iconLg,
            ),
          ),
          AppSpacing.h16,
          AppText(
            title: AppStrings.unlockChatsTitle,
            fontFamily: AppFonts.frauncesSemiBold,
            fontSize: AppFontSize.xl,
            color: AppColors.textPrimary(isDark),
          ),
          AppSpacing.h8,
          AppText(
            title: AppStrings.unlockChatsSubtitle,
            textAlign: TextAlign.center,
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
            height: 1.4,
          ),
          AppSpacing.h20,
          AppButton(
            label: AppStrings.viewPlansLabel,
            fullWidth: false,
            width: w * 0.52,
            height: AppSizes.buttonHeight - 6,
            onPressed: () =>
                showSubscriptionPromptSheet(context, isSuperlike: false),
          ),
        ],
      ),
    );
  }
}

class _EmptyMatches extends ConsumerWidget {
  final bool isDark;
  const _EmptyMatches({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite_border_rounded, size: 38, color: AppColors.primary),
              ),
              AppSpacing.h16,
              AppText(
                title: 'No new matches yet',
                fontFamily: AppFonts.frauncesSemiBold,
                fontSize: AppFontSize.lg,
                color: AppColors.textPrimary(isDark),
              ),
              AppSpacing.h8,
              AppText(
                title: 'Keep discovering people around you and find your match.',
                textAlign: TextAlign.center,
                fontFamily: AppFonts.urbanistReg,
                fontSize: AppFontSize.sm,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.h20,
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
                  elevation: 0,
                ),
                onPressed: () {
                  ref.read(bottomNavProvider.notifier).select(0);
                },
                icon: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 18),
                label: const Text(
                  'Keep Discovering',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.sm,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewMatchCard extends StatelessWidget {
  final MatchUser match;
  final bool isDark;

  const _NewMatchCard({required this.match, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final avatar = match.avatarUrl;
    final hasPhoto = avatar != null && avatar.isNotEmpty;

    return Column(
      children: [
        Container(
          height: 108,
          width: 84,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: AppRadius.lg,
            color: AppColors.card(isDark),
          ),
          child: hasPhoto
              ? Image.network(
            avatar,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) =>
                Icon(Icons.person, color: AppColors.textHint(isDark), size: 32),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Center(
                child: SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              );
            },
          )
              : Icon(Icons.person, color: AppColors.textHint(isDark), size: 32),
        ),
        AppSpacing.h4,
        AppText(
          title: match.firstName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xs,
          color: AppColors.textSecondary(isDark),
        ),
      ],
    );
  }
}

class _RoomTile extends ConsumerWidget {
  final ChatRoom room;
  final bool isDark;
  final String? fallbackPhotoUrl;
  final VoidCallback onTap;

  const _RoomTile({
    required this.room,
    required this.isDark,
    required this.fallbackPhotoUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = room.otherUser;
    final photoUrl = user.avatarUrl ?? fallbackPhotoUrl;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;

    // 🔑 NEW — never show a "live" online dot for a room I've blocked.
    final isOnline =
    room.isBlocked ? false : (ref.watch(presenceProvider)[user.id] ?? room.isOnline);

    final hasUnread = room.unreadCount > 0;

    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    final showCallPreview = room.callIsMostRecentActivity;

    // 🔑 UPDATED — blocked rooms always show "Blocked" as the preview,
    // regardless of what the last message/call actually was.
    final preview = room.isBlocked
        ? 'Blocked'
        : (showCallPreview
        ? room.lastVideoCall!.previewLabel(myId)
        : (room.lastMessagePreview?.isNotEmpty == true
        ? room.lastMessagePreview!
        : (room.canReply ? 'Say hi 👋' : 'Waiting to chat')));
    final previewTime = showCallPreview
        ? (room.lastVideoCall!.sortTime ?? room.lastMessageAt)
        : room.lastMessageAt;
    final missedCallPreview =
        !room.isBlocked && showCallPreview && room.lastVideoCall!.isMissedType;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: AppSizes.avatarMd / 2,
                  backgroundColor: AppColors.card(isDark),
                  backgroundImage: hasPhoto ? NetworkImage(photoUrl) : null,
                  child: hasPhoto
                      ? null
                      : Icon(Icons.person, color: AppColors.textHint(isDark)),
                ),
                if (isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 12,
                      width: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface(isDark),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AppSpacing.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title: user.firstName.isNotEmpty ? user.firstName : 'Match',
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
                  ),
                  AppSpacing.h4,
                  Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily:
                      (hasUnread || missedCallPreview) ? AppFonts.urbanistSemiBold : AppFonts.urbanistReg,
                      fontSize: AppFontSize.sm,
                      color: room.isBlocked
                          ? AppColors.textHint(isDark)
                          : (missedCallPreview
                          ? AppColors.error
                          : (hasUnread
                          ? AppColors.textPrimary(isDark)
                          : AppColors.textSecondary(isDark))),
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.w8,
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (previewTime != null)
                  Text(
                    _formatRoomTime(previewTime),
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.xs,
                      color: hasUnread
                          ? AppColors.primary
                          : AppColors.textHint(isDark),
                    ),
                  ),
                AppSpacing.h4,
                if (hasUnread)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 20),
                    child: Text(
                      room.unreadCount > 99 ? '99+' : '${room.unreadCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  )
                else if (isOnline)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C853)
                          .withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: AppRadius.circular,
                      border: Border.all(
                        color: const Color(0xFF00C853)
                            .withValues(alpha: isDark ? 0.50 : 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF00E676),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        AppText(
                          title: 'Online',
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.xs,
                          color: isDark
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFF15803D),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatRoomTime(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(local.year, local.month, local.day);

    if (msgDay == today) {
      final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
      final m = local.minute.toString().padLeft(2, '0');
      final period = local.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $period';
    }
    final yesterday = today.subtract(const Duration(days: 1));
    if (msgDay == yesterday) return 'Yesterday';
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}