import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/explore/screen/explore_screen.dart';
import 'package:date_your_love/featured/splash/provider/update_location_provider.dart';
import 'package:date_your_love/featured/swipe/model/banner_model.dart';
import 'package:date_your_love/featured/swipe/provider/banner_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/screen/profile_detail_screen.dart';
import 'package:date_your_love/featured/swipe/widgets/match_sheet.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_card.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SwipeScreen extends ConsumerStatefulWidget {
  const SwipeScreen({super.key});

  @override
  ConsumerState<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends ConsumerState<SwipeScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, GlobalKey<SwipeCardState>> _keys = {};
  int _filterIndex = -1;
  bool _hasPlayedEntrance = false;

  late final AnimationController _entranceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _entranceFade = CurvedAnimation(
    parent: _entranceController,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _entranceSlide =
      Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: Curves.easeOutCubic,
        ),
      );

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  GlobalKey<SwipeCardState> _keyFor(String id) =>
      _keys.putIfAbsent(id, () => GlobalKey<SwipeCardState>());

  void _maybePlayEntrance() {
    if (_hasPlayedEntrance) return;
    _hasPlayedEntrance = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _entranceController.forward(from: 0);
    });
  }

  void _handleSwiped(SwipeProfile profile, SwipeDirection direction) async {
    _keys.remove(profile.id);
    final notifier = ref.read(swipeProvider.notifier);
    final outcome = direction == SwipeDirection.left
        ? await notifier.reject()
        : await notifier.like();

    if (!mounted) return;
    if (outcome.status == SwipeActionStatus.limitReached) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
    } else if (outcome.status == SwipeActionStatus.matched &&
        outcome.matchedProfile != null) {
      showMatchCelebrationSheet(
        context,
        matchedName: outcome.matchedProfile!.name,
        matchedImageUrl: outcome.matchedProfile!.imageUrl,
      );
    }
  }

  Future<void> _handleSuperlikeSwiped(SwipeProfile profile) async {
    _keys.remove(profile.id);
    final outcome = await ref.read(swipeProvider.notifier).superlike();

    if (!mounted) return;
    if (outcome.status == SwipeActionStatus.limitReached) {
      showSubscriptionPromptSheet(context, isSuperlike: true);
    } else if (outcome.status == SwipeActionStatus.matched &&
        outcome.matchedProfile != null) {
      showMatchCelebrationSheet(
        context,
        matchedName: outcome.matchedProfile!.name,
        matchedImageUrl: outcome.matchedProfile!.imageUrl,
      );
    }
  }

  Future<void> _handleSuperlikeTap(List<SwipeProfile> deck) async {
    if (deck.isEmpty) return;
    final state = ref.read(swipeProvider).value;
    if (state != null && !state.canSuperlike) {
      showSubscriptionPromptSheet(context, isSuperlike: true);
      return;
    }
    final profile = deck.first;
    _keys.remove(profile.id);
    final outcome = await ref.read(swipeProvider.notifier).superlike();

    if (!mounted) return;
    if (outcome.status == SwipeActionStatus.limitReached) {
      showSubscriptionPromptSheet(context, isSuperlike: true);
    } else if (outcome.status == SwipeActionStatus.matched &&
        outcome.matchedProfile != null) {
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
    final state = ref.read(swipeProvider).value;
    if (state != null && !state.canLike) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
      return;
    }
    _triggerTopSwipe(SwipeDirection.right, deck);
  }

  void _handleRejectTap(List<SwipeProfile> deck) {
    if (deck.isEmpty) return;
    _triggerTopSwipe(SwipeDirection.left, deck);
  }

  void _triggerTopSwipe(SwipeDirection direction, List<SwipeProfile> deck) {
    if (deck.isEmpty) return;
    final key = _keys[deck.first.id];
    key?.currentState?.programmaticSwipe(direction);
  }

  void _openProfileDetail(SwipeProfile profile) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, animation, secondaryAnimation) =>
            ProfileDetailScreen(profile: profile),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutQuint,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final swipeAsync = ref.watch(swipeProvider);
    final isSyncingLocation = ref.watch(locationSyncProvider).isLoading;
    final activeBanner = ref.watch(activeBannerProvider).value;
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
              color: AppColors.goldLight.withValues(
                alpha: isDark ? 0.08 : 0.24,
              ),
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
            bottom: false,
            child: swipeAsync.when(
              loading: () => _FetchingNearbyView(isDark: isDark),
              error: (error, stackTrace) => isSyncingLocation
                  ? _FetchingNearbyView(isDark: isDark)
                  : _SwipeErrorView(
                      isDark: isDark,
                      onRetry: () =>
                          ref.read(swipeProvider.notifier).refreshDeck(),
                    ),
              data: (state) {
                _maybePlayEntrance();
                return _SwipeDeckView(
                  isDark: isDark,
                  state: state,
                  activeBanner: activeBanner,
                  onDismissBanner: activeBanner == null
                      ? null
                      : () => ref
                          .read(activeBannerProvider.notifier)
                          .dismiss(),
                  filterIndex: _filterIndex,
                  onFilterSelect: (i) => setState(() => _filterIndex = i),
                  entranceFade: _entranceFade,
                  entranceSlide: _entranceSlide,
                  keyFor: _keyFor,
                  onOpenDetail: _openProfileDetail,
                  onSwiped: _handleSwiped,
                  onSuperlikeSwiped: _handleSuperlikeSwiped,
                  onSuperlikeBlocked: _handleSuperlikeBlocked,
                  onRewind: () => ref.read(swipeProvider.notifier).rewind(),
                  onReject: () => _handleRejectTap(state.deck),
                  onLike: () => _handleLikeTap(state.deck),
                  onSuperlikeTap: () => _handleSuperlikeTap(state.deck),
                  onReloadDeck: () {
                    _hasPlayedEntrance = false;
                    ref.read(swipeProvider.notifier).refreshDeck();
                  },
                  onBoost: () {},
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FetchingNearbyView extends StatefulWidget {
  final bool isDark;
  const _FetchingNearbyView({required this.isDark});

  @override
  State<_FetchingNearbyView> createState() => _FetchingNearbyViewState();
}

class _FetchingNearbyViewState extends State<_FetchingNearbyView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 150,
              width: 150,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final delay in _ringDelays)
                        _PulseRing(
                          progress: (_pulseController.value + delay) % 1.0,
                          color: AppColors.gold,
                        ),
                      MilanzoEmblemBadge(
                        size: (context.screenWidth * 0.18).clamp(60.0, 76.0),
                      ),
                    ],
                  );
                },
              ),
            ),
            AppSpacing.h24,
            AppText(
              title: AppStrings.fetchingTitle,
              fontFamily: AppFonts.frauncesSemiBold,
              fontSize: AppFontSize.lg,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h8,
            AppText(
              title: AppStrings.fetchingBody,
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.sm,
              color: AppColors.textSecondary(isDark),
            ),
          ],
        ),
      ),
    );
  }
}

const _ringDelays = [0.0, 0.33, 0.66];

class _PulseRing extends StatelessWidget {
  final double progress;
  final Color color;
  const _PulseRing({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    final size = 64.0 + (progress * 86.0);
    final opacity = (1 - progress).clamp(0.0, 1.0) * 0.5;
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: opacity), width: 2),
      ),
    );
  }
}

class _SwipeErrorView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRetry;
  const _SwipeErrorView({required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 56,
              color: AppColors.textHint(isDark),
            ),
            AppSpacing.h16,
            AppText(
              title: AppStrings.swipeErrorTitle,
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.lg,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h8,
            AppText(
              title: AppStrings.swipeErrorBody,
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.sm,
              color: AppColors.textSecondary(isDark),
            ),
            AppSpacing.h16,
            TextButton(
              onPressed: onRetry,
              child: AppText(
                title: AppStrings.swipeErrorRetry,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.sm,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeDeckView extends StatelessWidget {
  final bool isDark;
  final SwipeState state;
  final PromoBanner? activeBanner;
  final VoidCallback? onDismissBanner;
  final int filterIndex;
  final ValueChanged<int> onFilterSelect;
  final Animation<double> entranceFade;
  final Animation<Offset> entranceSlide;
  final GlobalKey<SwipeCardState> Function(String id) keyFor;
  final ValueChanged<SwipeProfile> onOpenDetail;
  final void Function(SwipeProfile profile, SwipeDirection direction) onSwiped;
  final ValueChanged<SwipeProfile> onSuperlikeSwiped;
  final VoidCallback onSuperlikeBlocked;
  final VoidCallback onRewind;
  final VoidCallback onReject;
  final VoidCallback onLike;
  final VoidCallback onSuperlikeTap;
  final VoidCallback onReloadDeck;
  final VoidCallback onBoost;

  const _SwipeDeckView({
    required this.isDark,
    required this.state,
    this.activeBanner,
    this.onDismissBanner,
    required this.filterIndex,
    required this.onFilterSelect,
    required this.entranceFade,
    required this.entranceSlide,
    required this.keyFor,
    required this.onOpenDetail,
    required this.onSwiped,
    required this.onSuperlikeSwiped,
    required this.onSuperlikeBlocked,
    required this.onRewind,
    required this.onReject,
    required this.onLike,
    required this.onSuperlikeTap,
    required this.onReloadDeck,
    required this.onBoost,
  });

  @override
  Widget build(BuildContext context) {
    final deck = state.deck;
    final w = context.screenWidth;
    final emblemSize = (w * 0.105).clamp(36.0, 44.0);

    return Column(
      children: [
        if (activeBanner != null)
          _PromoBannerCard(
            banner: activeBanner!,
            onTap: () => showSubscriptionPromptSheet(
              context,
              isSuperlike: false,
              fromHome: true,
            ),
            onDismiss: onDismissBanner,
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(w * 0.045, 6, w * 0.045, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MilanzoEmblemBadge(size: emblemSize),
                  AppSpacing.w8,
                  AppText(
                    title: AppStrings.appName,
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: AppFontSize.xl,
                    color: AppColors.textPrimary(isDark),
                    letterSpacing: 0.3,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ExploreScreen(),
                      ),
                    ),
                    borderRadius: AppRadius.circular,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card(isDark).withValues(alpha: 0.85),
                        borderRadius: AppRadius.circular,
                        border: Border.all(
                          color: isDark
                              ? AppColors.border(isDark)
                              : AppColors.gold.withValues(alpha: 0.32),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.explore_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          AppSpacing.w4,
                          AppText(
                            title: 'Explore',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.xs,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppSpacing.w8,
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card(isDark).withValues(alpha: 0.85),
                      borderRadius: AppRadius.circular,
                      border: Border.all(
                        color: isDark
                            ? AppColors.border(isDark)
                            : AppColors.gold.withValues(alpha: 0.32),
                      ),
                    ),
                    child: _PageDots(
                      count: deck.isNotEmpty ? deck.first.photoCount : 1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        AppSpacing.h6,
        Expanded(
          child: FadeTransition(
            opacity: entranceFade,
            child: SlideTransition(
              position: entranceSlide,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: deck.isEmpty
                    ? _EmptyDeck(isDark: isDark, onReset: onReloadDeck)
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          for (
                            int i = (deck.length > 3 ? 3 : deck.length) - 1;
                            i >= 0;
                            i--
                          )
                            _StackedCard(
                              index: i,
                              child: SwipeCard(
                                key: keyFor(deck[i].id),
                                profile: deck[i],
                                isDark: isDark,
                                isTop: i == 0,
                                canSuperlike: state.canSuperlike,
                                onTapUp: () => onOpenDetail(deck[i]),
                                onSwiped: (dir) => onSwiped(deck[i], dir),
                                onSuperlike: () => onSuperlikeSwiped(deck[i]),
                                onSuperlikeBlocked: onSuperlikeBlocked,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        AppSpacing.h12,
        _ActionBar(
          isDark: isDark,
          hasCards: deck.isNotEmpty,
          hasHistory: state.history.isNotEmpty,
          onRewind: onRewind,
          onReject: onReject,
          onLike: onLike,
          onSuperlike: onSuperlikeTap,
          onBoost: onBoost,
        ),
        AppSpacing.h16,
      ],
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

class _EmptyDeck extends StatelessWidget {
  final bool isDark;
  final VoidCallback onReset;
  const _EmptyDeck({required this.isDark, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.7, end: 1.0),
            duration: const Duration(milliseconds: 500),
            curve: Curves.elasticOut,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Icon(
              Icons.favorite_border_rounded,
              size: 64,
              color: AppColors.textHint(isDark),
            ),
          ),
          AppSpacing.h16,
          AppText(
            title: AppStrings.emptyDeckTitle,
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
          ),
          AppSpacing.h4,
          AppText(
            title: AppStrings.emptyDeckBody,
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
          ),
          AppSpacing.h16,
          TextButton(
            onPressed: onReset,
            child: const AppText(title: AppStrings.reloadDeckLabel),
          ),
        ],
      ),
    );
  }
}

// class _FilterBar extends StatelessWidget {
//   final bool isDark;
//   final int selected;
//   final ValueChanged<int> onSelect;
//   const _FilterBar({required this.isDark, required this.selected, required this.onSelect});
//
//   @override
//   Widget build(BuildContext context) {
//     final tabs = AppStrings.swipeFilterTabs;
//     return Padding(
//       padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
//       child: Row(
//         children: [
//           _RoundIconButton(icon: Icons.tune_rounded, isDark: isDark, onTap: () {}),
//           AppSpacing.w14,
//           Container(height: 20, width: 1, color: AppColors.divider(isDark)),
//           AppSpacing.w14,
//           Expanded(
//             child: SingleChildScrollView(
//               scrollDirection: Axis.horizontal,
//               child: Row(
//                 children: List.generate(tabs.length, (i) {
//                   final isSelected = i == selected;
//                   return Padding(
//                     padding: const EdgeInsets.only(right: 10),
//                     child: _FilterPill(
//                       label: tabs[i],
//                       isDark: isDark,
//                       isSelected: isSelected,
//                       badgeCount: i == 0 ? 1 : null,
//                       onTap: () => onSelect(i),
//                     ),
//                   );
//                 }),
//               ),
//             ),
//           ),
//           AppSpacing.w10,
//           _RoundIconButton(icon: Icons.bolt_rounded, isDark: isDark, onTap: () {}, isAccent: true),
//         ],
//       ),
//     );
//   }
// }

class _FilterPill extends StatefulWidget {
  final String label;
  final bool isDark;
  final bool isSelected;
  final int? badgeCount;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isDark,
    required this.isSelected,
    required this.onTap,
    this.badgeCount,
  });

  @override
  State<_FilterPill> createState() => _FilterPillState();
}

class _FilterPillState extends State<_FilterPill> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final isSelected = widget.isSelected;

    final bg = isSelected
        ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12)
        : Colors.transparent;
    final border = isSelected
        ? AppColors.primary.withValues(alpha: isDark ? 0.55 : 0.35)
        : Colors.transparent;
    final textColor = isSelected
        ? AppColors.primary
        : AppColors.textSecondary(isDark);

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapCancel: () => setState(() => _scale = 1),
      onTapUp: (_) => setState(() => _scale = 1),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.circular,
            border: Border.all(color: border, width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontFamily: isSelected
                      ? AppFonts.urbanistBold
                      : AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: textColor,
                ),
                child: AppText(
                  title: widget.label,
                  fontSize: AppFontSize.sm,
                  fontWeight: AppFontWeights.bold,
                ),
              ),
              if (widget.badgeCount != null) ...[
                AppSpacing.w4,
                Container(
                  height: 18,
                  width: 18,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: AppText(
                    title: '${widget.badgeCount}',
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.xs,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  const _PageDots({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == 0;
        return AnimatedContainer(
          duration: AppDurations.fast,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 6,
          width: isActive ? 18 : 6,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary
                : AppColors.violet.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _ActionBar extends StatelessWidget {
  final bool isDark;
  final bool hasCards;
  final bool hasHistory;
  final VoidCallback onRewind;
  final VoidCallback onReject;
  final VoidCallback onLike;
  final VoidCallback onSuperlike;
  final VoidCallback onBoost;

  const _ActionBar({
    required this.isDark,
    required this.hasCards,
    required this.hasHistory,
    required this.onRewind,
    required this.onReject,
    required this.onLike,
    required this.onSuperlike,
    required this.onBoost,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ActionButton(
          icon: Icons.replay_rounded,
          accent: const Color(0xFF38BDF8),
          isDark: isDark,
          size: 44,
          iconSize: 22,
          enabled: hasHistory,
          onTap: onRewind,
        ),
        _ActionButton(
          icon: Icons.close_rounded,
          accent: AppColors.primary,
          isDark: isDark,
          size: 56,
          iconSize: 32,
          enabled: hasCards,
          onTap: onReject,
        ),
        _ActionButton(
          icon: Icons.star_rounded,
          accent: const Color(0xFFFFC400),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE57F), Color(0xFFFFAB00)],
          ),
          isDark: isDark,
          size: 62,
          iconSize: 45,
          enabled: hasCards,
          onTap: onSuperlike,
        ),
        _ActionButton(
          icon: Icons.favorite_rounded,
          accent: AppColors.primary,
          gradient: AppColors.primaryGradient,
          isDark: isDark,
          size: 56,
          iconSize: 31,
          enabled: hasCards,
          onTap: onLike,
        ),
        _ActionButton(
          icon: Icons.send_rounded,
          accent: const Color(0xFFC06BFF),
          isDark: isDark,
          size: 44,
          iconSize: 22,
          enabled: hasCards,
          onTap: onBoost,
        ),
      ],
    );
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final Color accent;
  final Gradient? gradient;
  final bool isDark;
  final double size;
  final double iconSize;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.accent,
    this.gradient,
    required this.isDark,
    required this.size,
    required this.iconSize,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  double _scale = 1;

  void _setPressed(bool pressed) {
    if (!widget.enabled) return;
    setState(() => _scale = pressed ? 0.84 : 1);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg = AppColors.card(isDark).withValues(alpha: isDark ? 0.90 : 0.96);
    final border = isDark
        ? AppColors.gold.withValues(alpha: 0.22)
        : widget.accent.withValues(alpha: 0.28);

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: widget.onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: _scale),
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        builder: (context, value, child) =>
            Transform.scale(scale: value, child: child),
        child: Opacity(
          opacity: widget.enabled ? 1 : 0.4,
          child: Container(
            height: widget.size,
            width: widget.size,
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
            child: widget.gradient != null
                ? ShaderMask(
                    shaderCallback: (bounds) =>
                        widget.gradient!.createShader(bounds),
                    child: Icon(
                      widget.icon,
                      size: widget.iconSize,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    widget.icon,
                    size: widget.iconSize,
                    color: widget.accent,
                  ),
          ),
        ),
      ),
    );
  }
}

class _PromoBannerCard extends StatelessWidget {
  final PromoBanner banner;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;

  const _PromoBannerCard({
    required this.banner,
    required this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final w = context.screenWidth;
    final iconUrl = banner.displayIconUrl;

    return Padding(
      padding: EdgeInsets.fromLTRB(w * 0.045, 6, w * 0.045, 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF4F3B0D),
                Color(0xFF352608),
                Color(0xFF1F1604),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFF3C65F).withValues(alpha: 0.72),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB38218).withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.28),
                    width: 0.8,
                  ),
                ),
                child: iconUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.network(
                          iconUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xFFFFD54F),
                            size: 26,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD54F),
                        size: 26,
                      ),
              ),
              AppSpacing.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      banner.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: 15,
                        letterSpacing: 0.15,
                        color: Color(0xFFFFE074),
                        height: 1.2,
                      ),
                    ),
                    if (banner.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        banner.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.90),
                          height: 1.25,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AppSpacing.w8,
              GestureDetector(
                onTap: onDismiss,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.85),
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
