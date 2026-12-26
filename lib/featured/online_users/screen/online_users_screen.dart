import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/screen/chat_room_screen.dart';
import 'package:date_your_love/featured/online_users/model/online_user_model.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/speech_audio_player_card.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OnlineUsersScreen extends ConsumerWidget {
  const OnlineUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final state = ref.watch(onlineUsersProvider);
    final w = context.screenWidth;
    final glowSize = w * 0.65;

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
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                ref.read(onlineUsersProvider.notifier).refresh();
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: AppPadding.screen,
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        AppText(
                                          title: 'Online Now',
                                          fontFamily: AppFonts.frauncesSemiBold,
                                          fontSize: AppFontSize.title,
                                          color: AppColors.textPrimary(isDark),
                                        ),
                                        AppSpacing.w10,
                                        _LiveCountPill(
                                          count: state.count,
                                          isConnected: state.isConnected,
                                          isDark: isDark,
                                        ),
                                      ],
                                    ),
                                    AppSpacing.h4,
                                    AppText(
                                      title: state.isConnected
                                          ? 'People active right now'
                                          : 'Connecting to live server...',
                                      fontFamily: AppFonts.urbanistReg,
                                      fontSize: AppFontSize.md,
                                      color: AppColors.textSecondary(isDark),
                                    ),
                                  ],
                                ),
                              ),
                              AppSpacing.w8,
                              InkWell(
                                onTap: () => ref
                                    .read(onlineUsersProvider.notifier)
                                    .refresh(),
                                borderRadius: AppRadius.circular,
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface(isDark)
                                        .withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.border(isDark),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.refresh_rounded,
                                    size: 20,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AppSpacing.h16,
                          Container(
                            height: 1,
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
                          AppSpacing.h12,
                        ],
                      ),
                    ),
                  ),
                  if (!state.isConnected && !state.hasReceivedInitial)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                            AppSpacing.h14,
                            AppText(
                              title: 'Connecting to online users...',
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: AppFontSize.md,
                              color: AppColors.textSecondary(isDark),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (state.users.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyOnlineView(
                        isDark: isDark,
                        onRefresh: () =>
                            ref.read(onlineUsersProvider.notifier).refresh(),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.72,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final user = state.users[index];
                            return _OnlineUserCard(
                              user: user,
                              isDark: isDark,
                              onTap: () => _showUserDetailSheet(
                                context,
                                ref,
                                user,
                                isDark,
                              ),
                              onChatTap: () =>
                                  _openChatWithUser(context, ref, user),
                            );
                          },
                          childCount: state.users.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showUserDetailSheet(
    BuildContext context,
    WidgetRef ref,
    OnlineUser user,
    bool isDark,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OnlineUserDetailSheet(
        user: user,
        isDark: isDark,
        onChatTap: () {
          Navigator.of(context).pop();
          _openChatWithUser(context, ref, user);
        },
      ),
    );
  }

  void _openChatWithUser(
    BuildContext context,
    WidgetRef ref,
    OnlineUser user,
  ) {
    final rooms = ref.read(chatRoomsProvider).value ?? const <ChatRoom>[];
    final existing = rooms.where((r) => r.otherUser.id == user.id).firstOrNull;

    context.push(
      AppRoutes.chatRoom,
      extra: ChatRoomRouteArgs(
        roomId: existing?.roomId ?? '',
        otherUser: existing?.otherUser ??
            ChatRoomUser(
              id: user.id,
              firstName: user.firstName,
              photos: user.images,
            ),
        canReply: existing?.canReply ?? true,
      ),
    );
  }
}

class _LiveCountPill extends StatelessWidget {
  final int count;
  final bool isConnected;
  final bool isDark;

  const _LiveCountPill({
    required this.count,
    required this.isConnected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = isConnected ? const Color(0xFF22C55E) : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dotColor.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: AppRadius.circular,
        border: Border.all(color: dotColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          AppSpacing.w6,
          AppText(
            title: '$count',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.sm,
            color: AppColors.textPrimary(isDark),
          ),
        ],
      ),
    );
  }
}

class _OnlineUserCard extends StatelessWidget {
  final OnlineUser user;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onChatTap;

  const _OnlineUserCard({
    required this.user,
    required this.isDark,
    required this.onTap,
    required this.onChatTap,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = user.avatarUrl;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final subtitle = user.lookingFor ??
        user.job ??
        user.relationshipType ??
        user.about ??
        'Active now';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: AppColors.gold.withValues(alpha: isDark ? 0.25 : 0.35),
          ),
          boxShadow: [
            AppColors.softShadow(opacity: isDark ? 0.35 : 0.12, blur: 18),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasPhoto)
              Image.network(
                photoUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _AvatarFallback(isDark: isDark),
              )
            else
              _AvatarFallback(isDark: isDark),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.16),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.84),
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.58),
                  borderRadius: AppRadius.circular,
                  border: Border.all(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    AppSpacing.w4,
                    const AppText(
                      title: 'Online',
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            if (user.isVerified)
              const Positioned(
                top: 10,
                right: 10,
                child: Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF38BDF8),
                  size: 20,
                ),
              ),
            Positioned(
              left: 12,
              right: 10,
              bottom: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          title: user.age != null
                              ? '${user.firstName}, ${user.age}'
                              : user.firstName,
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.lg,
                          color: Colors.white,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        AppSpacing.h4,
                        AppText(
                          title: subtitle,
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.xs,
                          color: Colors.white.withValues(alpha: 0.85),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.w8,
                  GestureDetector(
                    onTap: onChatTap,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.chat_bubble_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  final bool isDark;
  const _AvatarFallback({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.card(isDark),
      child: Icon(
        Icons.person_rounded,
        size: 56,
        color: AppColors.textHint(isDark),
      ),
    );
  }
}

class _EmptyOnlineView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRefresh;

  const _EmptyOnlineView({
    required this.isDark,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              color: AppColors.primary,
              size: 36,
            ),
          ),
          AppSpacing.h16,
          AppText(
            title: 'No one is online right now',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
            textAlign: TextAlign.center,
          ),
          AppSpacing.h8,
          AppText(
            title: 'Pull down or tap refresh to check again.',
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.md,
            color: AppColors.textSecondary(isDark),
            textAlign: TextAlign.center,
          ),
          AppSpacing.h20,
          ElevatedButton.icon(
            onPressed: onRefresh,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const AppText(
              title: 'Refresh',
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.md,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _OnlineUserDetailSheet extends StatefulWidget {
  final OnlineUser user;
  final bool isDark;
  final VoidCallback onChatTap;

  const _OnlineUserDetailSheet({
    required this.user,
    required this.isDark,
    required this.onChatTap,
  });

  @override
  State<_OnlineUserDetailSheet> createState() => _OnlineUserDetailSheetState();
}

class _OnlineUserDetailSheetState extends State<_OnlineUserDetailSheet> {
  int _photoIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isDark = widget.isDark;
    final images = user.images;

    final detailChips = <({IconData icon, String label})>[
      if (user.lookingFor != null)
        (icon: Icons.favorite_outline_rounded, label: user.lookingFor!),
      if (user.relationshipType != null)
        (icon: Icons.people_outline_rounded, label: user.relationshipType!),
      if (user.job != null) (icon: Icons.work_outline_rounded, label: user.job!),
      if (user.education != null)
        (icon: Icons.school_outlined, label: user.education!),
      if (user.heightCm != null)
        (icon: Icons.height_rounded, label: '${user.heightCm} cm'),
      if (user.gender != null)
        (icon: Icons.person_outline_rounded, label: user.gender!),
      if (user.pronouns != null)
        (icon: Icons.record_voice_over_outlined, label: user.pronouns!),
      if (user.religion != null)
        (icon: Icons.auto_awesome_outlined, label: user.religion!),
      if (user.zodiac != null)
        (icon: Icons.nights_stay_outlined, label: user.zodiac!),
      if (user.familyPlan != null)
        (icon: Icons.home_outlined, label: user.familyPlan!),
      if (user.communicationStyle != null)
        (icon: Icons.chat_bubble_outline_rounded, label: user.communicationStyle!),
      if (user.loveStyle != null)
        (icon: Icons.volunteer_activism_outlined, label: user.loveStyle!),
      if (user.pets != null) (icon: Icons.pets_rounded, label: user.pets!),
      if (user.lifestyleSmoking != null)
        (icon: Icons.smoking_rooms_outlined, label: user.lifestyleSmoking!),
      if (user.lifestyleDrinking != null)
        (icon: Icons.local_bar_outlined, label: user.lifestyleDrinking!),
      if (user.lifestyleWorkout != null)
        (icon: Icons.fitness_center_rounded, label: user.lifestyleWorkout!),
      if (user.diet != null)
        (icon: Icons.restaurant_outlined, label: user.diet!),
    ];

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider(isDark),
                  borderRadius: AppRadius.circular,
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    if (images.isNotEmpty) ...[
                      SizedBox(
                        height: 320,
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: PageView.builder(
                                itemCount: images.length,
                                onPageChanged: (i) =>
                                    setState(() => _photoIndex = i),
                                itemBuilder: (_, i) => Image.network(
                                  images[i],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder: (_, _, _) =>
                                      _AvatarFallback(isDark: isDark),
                                ),
                              ),
                            ),
                            if (images.length > 1)
                              Positioned(
                                bottom: 12,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(images.length, (i) {
                                    final active = i == _photoIndex;
                                    return Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      width: active ? 18 : 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: active
                                            ? Colors.white
                                            : Colors.white.withValues(alpha: 0.45),
                                        borderRadius: AppRadius.circular,
                                      ),
                                    );
                                  }),
                                ),
                              ),
                          ],
                        ),
                      ),
                      AppSpacing.h18,
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: AppText(
                            title: user.age != null
                                ? '${user.firstName}, ${user.age}'
                                : user.firstName,
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.title,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        if (user.isVerified) ...[
                          const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF38BDF8),
                            size: 22,
                          ),
                          AppSpacing.w8,
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E)
                                .withValues(alpha: 0.14),
                            borderRadius: AppRadius.circular,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 8,
                                color: Color(0xFF22C55E),
                              ),
                              AppSpacing.w6,
                              AppText(
                                title: 'Online',
                                fontFamily: AppFonts.urbanistBold,
                                fontSize: AppFontSize.xs,
                                color: Color(0xFF22C55E),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (user.about != null) ...[
                      AppSpacing.h14,
                      _SectionTitle(title: 'About', isDark: isDark),
                      AppSpacing.h6,
                      AppText(
                        title: user.about!,
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: AppFontSize.md,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ],
                    if (user.speechAudio != null &&
                        user.speechAudio!.isNotEmpty) ...[
                      AppSpacing.h16,
                      SpeechAudioPlayerCard(
                        audioUrl: user.speechAudio!,
                        speechText: user.speechText,
                        speechLanguage: user.speechLanguage,
                        isDark: isDark,
                      ),
                    ],
                    if (user.prompt != null) ...[
                      AppSpacing.h16,
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.card(isDark),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border(isDark)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              title: 'Prompt',
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: AppFontSize.xs,
                              color: AppColors.primary,
                            ),
                            AppSpacing.h6,
                            AppText(
                              title: user.prompt!,
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: AppFontSize.md,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (detailChips.isNotEmpty) ...[
                      AppSpacing.h18,
                      _SectionTitle(title: 'Basics & Lifestyle', isDark: isDark),
                      AppSpacing.h10,
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: detailChips
                            .map(
                              (c) => _InfoChip(
                                icon: c.icon,
                                label: c.label,
                                isDark: isDark,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (user.openTo.isNotEmpty) ...[
                      AppSpacing.h18,
                      _SectionTitle(title: 'Open To', isDark: isDark),
                      AppSpacing.h10,
                      _TagWrap(tags: user.openTo, isDark: isDark),
                    ],
                    if (user.interests.isNotEmpty) ...[
                      AppSpacing.h18,
                      _SectionTitle(title: 'Interests', isDark: isDark),
                      AppSpacing.h10,
                      _TagWrap(tags: user.interests, isDark: isDark),
                    ],
                    if (user.languages.isNotEmpty) ...[
                      AppSpacing.h18,
                      _SectionTitle(title: 'Languages', isDark: isDark),
                      AppSpacing.h10,
                      _TagWrap(tags: user.languages, isDark: isDark),
                    ],
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).padding.bottom + 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface(isDark),
                  border: Border(
                    top: BorderSide(color: AppColors.border(isDark)),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: AppRadius.circular,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: widget.onChatTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppRadius.circular,
                        ),
                      ),
                      icon: const Icon(
                        Icons.chat_bubble_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                      label: AppText(
                        title: 'Chat with ${user.firstName}',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.md,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isDark;

  const _SectionTitle({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return AppText(
      title: title,
      fontFamily: AppFonts.urbanistBold,
      fontSize: AppFontSize.md,
      color: AppColors.textPrimary(isDark),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _InfoChip({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.circular,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          AppSpacing.w6,
          AppText(
            title: label,
            fontFamily: AppFonts.urbanistMed,
            fontSize: AppFontSize.sm,
            color: AppColors.textPrimary(isDark),
          ),
        ],
      ),
    );
  }
}

class _TagWrap extends StatelessWidget {
  final List<String> tags;
  final bool isDark;

  const _TagWrap({required this.tags, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tags
          .map(
            (t) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: AppRadius.circular,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.35),
                ),
              ),
              child: AppText(
                title: t,
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.sm,
                color: AppColors.textPrimary(isDark),
              ),
            ),
          )
          .toList(),
    );
  }
}
