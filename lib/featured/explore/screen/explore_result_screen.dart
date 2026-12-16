import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/explore/provider/explore_deck_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/screen/profile_detail_screen.dart';
import 'package:date_your_love/featured/swipe/widgets/match_sheet.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_card.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExploreSwipeScreen extends ConsumerStatefulWidget {
  final int goalId;
  final String goalLabel;
  const ExploreSwipeScreen({super.key, required this.goalId, required this.goalLabel});

  @override
  ConsumerState<ExploreSwipeScreen> createState() => _ExploreSwipeScreenState();
}

class _ExploreSwipeScreenState extends ConsumerState<ExploreSwipeScreen> {
  final Map<String, GlobalKey<SwipeCardState>> _keys = {};

  GlobalKey<SwipeCardState> _keyFor(String id) =>
      _keys.putIfAbsent(id, () => GlobalKey<SwipeCardState>());

  void _handleSwiped(SwipeProfile profile, SwipeDirection direction) async {
    _keys.remove(profile.id);
    final notifier = ref.read(exploreDeckProvider(widget.goalId).notifier);
    final outcome = direction == SwipeDirection.left
        ? await notifier.reject()
        : await notifier.like();

    if (!mounted) return;
    if (outcome.status == SwipeActionStatus.limitReached) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
    } else if (outcome.status == SwipeActionStatus.matched && outcome.matchedProfile != null) {
      showMatchCelebrationSheet(
        context,
        matchedName: outcome.matchedProfile!.name,
        matchedImageUrl: outcome.matchedProfile!.imageUrl,
      );
    }
  }

  Future<void> _handleSuperlikeSwiped(SwipeProfile profile) async {
    _keys.remove(profile.id);
    final outcome = await ref.read(exploreDeckProvider(widget.goalId).notifier).superlike();

    if (!mounted) return;
    if (outcome.status == SwipeActionStatus.limitReached) {
      showSubscriptionPromptSheet(context, isSuperlike: true);
    } else if (outcome.status == SwipeActionStatus.matched && outcome.matchedProfile != null) {
      showMatchCelebrationSheet(
        context,
        matchedName: outcome.matchedProfile!.name,
        matchedImageUrl: outcome.matchedProfile!.imageUrl,
      );
    }
  }

  void _handleSuperlikeBlocked() {
    showSubscriptionPromptSheet(context, isSuperlike: true);
  }

  void _handleLikeTap(List<SwipeProfile> deck) {
    if (deck.isEmpty) return;
    final globalState = ref.read(swipeProvider).value;
    if (globalState != null && !globalState.canLike) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
      return;
    }
    _trigger(SwipeDirection.right, deck);
  }

  void _handleRejectTap(List<SwipeProfile> deck) {
    if (deck.isEmpty) return;
    _trigger(SwipeDirection.left, deck);
  }

  Future<void> _handleSuperlikeTap(List<SwipeProfile> deck) async {
    if (deck.isEmpty) return;
    final globalState = ref.read(swipeProvider).value;
    if (globalState != null && !globalState.canSuperlike) {
      showSubscriptionPromptSheet(context, isSuperlike: true);
      return;
    }
    await _handleSuperlikeSwiped(deck.first);
  }

  void _trigger(SwipeDirection direction, List<SwipeProfile> deck) {
    if (deck.isEmpty) return;
    _keys[deck.first.id]?.currentState?.programmaticSwipe(direction);
  }

  void _openDetail(SwipeProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProfileDetailScreen(profile: profile)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final deckAsync = ref.watch(exploreDeckProvider(widget.goalId));
    final canSuperlike = ref.watch(swipeProvider).value?.canSuperlike ?? true;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.bg(isDark),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary(isDark)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: AppText(
          title: widget.goalLabel,
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.lg,
          color: AppColors.textPrimary(isDark),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: deckAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.textHint(isDark)),
                  AppSpacing.h16,
                  AppText(
                    title: 'Couldn\'t load profiles',
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.lg,
                    color: AppColors.textPrimary(isDark),
                  ),
                  AppSpacing.h16,
                  TextButton(
                    onPressed: () =>
                        ref.read(exploreDeckProvider(widget.goalId).notifier).refreshDeck(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (state) {
            final deck = state.deck;
            return Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: deck.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.favorite_border_rounded,
                              size: 64, color: AppColors.textHint(isDark)),
                          AppSpacing.h16,
                          AppText(
                            title: 'No one matches this goal right now',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.md,
                            color: AppColors.textPrimary(isDark),
                          ),
                          AppSpacing.h16,
                          TextButton(
                            onPressed: () => ref
                                .read(exploreDeckProvider(widget.goalId).notifier)
                                .refreshDeck(),
                            child: const Text('Refresh'),
                          ),
                        ],
                      ),
                    )
                        : Stack(
                      alignment: Alignment.center,
                      children: [
                        for (int i = (deck.length > 3 ? 3 : deck.length) - 1; i >= 0; i--)
                          _StackedCard(
                            index: i,
                            child: SwipeCard(
                              key: _keyFor(deck[i].id),
                              profile: deck[i],
                              isDark: isDark,
                              isTop: i == 0,
                              canSuperlike: canSuperlike,
                              onTapUp: () => _openDetail(deck[i]),
                              onSwiped: (dir) => _handleSwiped(deck[i], dir),
                              onSuperlike: () => _handleSuperlikeSwiped(deck[i]),
                              onSuperlikeBlocked: _handleSuperlikeBlocked,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                AppSpacing.h12,
                _ActionRow(
                  isDark: isDark,
                  hasCards: deck.isNotEmpty,
                  onReject: () => _handleRejectTap(deck),
                  onSuperlike: () => _handleSuperlikeTap(deck),
                  onLike: () => _handleLikeTap(deck),
                ),
                AppSpacing.h16,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StackedCard extends StatelessWidget {
  final int index;
  final Widget child;
  const _StackedCard({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final scale = 1 - (index * 0.04);
    final dy = index * 14.0;
    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: Offset(0, dy / 400),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        child: IgnorePointer(ignoring: index != 0, child: child),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final bool isDark;
  final bool hasCards;
  final VoidCallback onReject;
  final VoidCallback onSuperlike;
  final VoidCallback onLike;

  const _ActionRow({
    required this.isDark,
    required this.hasCards,
    required this.onReject,
    required this.onSuperlike,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _CircleButton(
          icon: Icons.close_rounded,
          accent: AppColors.nope,
          isDark: isDark,
          size: 56,
          iconSize: 28,
          enabled: hasCards,
          onTap: onReject,
        ),
        _CircleButton(
          icon: Icons.star_rounded,
          accent: const Color(0xFF3AB0FF),
          isDark: isDark,
          size: 62,
          iconSize: 30,
          enabled: hasCards,
          onTap: onSuperlike,
        ),
        _CircleButton(
          icon: Icons.favorite_rounded,
          accent: AppColors.primary,
          isDark: isDark,
          size: 56,
          iconSize: 26,
          enabled: hasCards,
          onTap: onLike,
        ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final bool isDark;
  final double size;
  final double iconSize;
  final bool enabled;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.accent,
    required this.isDark,
    required this.size,
    required this.iconSize,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xCC1C1C1C) : AppColors.surface(isDark);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : accent.withValues(alpha: 0.22);

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          height: size,
          width: size,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 1.2),
            boxShadow: [
              isDark
                  ? AppColors.softShadow(opacity: 0.4, blur: 16)
                  : AppColors.softShadow(opacity: 0.14, blur: 18),
            ],
          ),
          child: Icon(icon, size: iconSize, color: accent),
        ),
      ),
    );
  }
}