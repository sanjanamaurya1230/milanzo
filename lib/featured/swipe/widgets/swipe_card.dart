import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/widgets/send_msg_screen.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SwipeDirection { left, right }

class SwipeCard extends ConsumerStatefulWidget {
  final SwipeProfile profile;
  final bool isDark;
  final bool isTop;
  final bool canSuperlike;
  final ValueChanged<SwipeDirection> onSwiped;
  final VoidCallback onTapUp;
  final VoidCallback onSuperlike;
  final VoidCallback onSuperlikeBlocked;

  const SwipeCard({
    super.key,
    required this.profile,
    required this.isDark,
    required this.isTop,
    required this.canSuperlike,
    required this.onSwiped,
    required this.onTapUp,
    required this.onSuperlike,
    required this.onSuperlikeBlocked,
  });

  @override
  ConsumerState<SwipeCard> createState() => SwipeCardState();
}

class SwipeCardState extends ConsumerState<SwipeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flingController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  Animation<Offset>? _flingAnim;
  Animation<double>? _flingRotationAnim;

  Offset _drag = Offset.zero;
  Size _screenSize = Size.zero;

  int _currentPhotoIndex = 0;

  static const double _swipeThreshold = 110;
  static const double _superlikeThreshold = 100;

  @override
  void didUpdateWidget(SwipeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.id != widget.profile.id) {
      _currentPhotoIndex = 0;
    }
  }

  @override
  void dispose() {
    _flingController.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_flingController.isAnimating) return;
    setState(() => _drag += details.delta);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_flingController.isAnimating) return;

    final vx = details.velocity.pixelsPerSecond.dx;
    final vy = details.velocity.pixelsPerSecond.dy;

    final draggedUpEnough = _drag.dy < -_superlikeThreshold || vy < -700;
    final draggedUpMoreThanSideways = _drag.dy.abs() > _drag.dx.abs();

    if (draggedUpEnough && draggedUpMoreThanSideways) {
      if (widget.canSuperlike) {
        _flingUp();
      } else {
        _snapBack();
        widget.onSuperlikeBlocked();
      }
    } else if (_drag.dx > _swipeThreshold || vx > 700) {
      _fling(SwipeDirection.right);
    } else if (_drag.dx < -_swipeThreshold || vx < -700) {
      _fling(SwipeDirection.left);
    } else {
      _snapBack();
    }
  }

  void _snapBack() {
    _flingAnim = Tween<Offset>(begin: _drag, end: Offset.zero).animate(
      CurvedAnimation(parent: _flingController, curve: Curves.easeOutBack),
    );
    _flingRotationAnim = Tween<double>(begin: _rotation, end: 0).animate(
      CurvedAnimation(parent: _flingController, curve: Curves.easeOutBack),
    );
    _flingController
      ..addListener(_onFlingTick)
      ..forward(from: 0).whenComplete(() {
        _flingController.removeListener(_onFlingTick);
        setState(() => _drag = Offset.zero);
      });
  }

  void programmaticSwipe(SwipeDirection direction) => _fling(direction);

  void _fling(SwipeDirection direction) {
    final w = _screenSize.width == 0 ? 400.0 : _screenSize.width;

    final target = direction == SwipeDirection.right
        ? Offset(w * 1.6, _drag.dy)
        : Offset(-w * 1.6, _drag.dy);

    _flingAnim = Tween<Offset>(begin: _drag, end: target)
        .animate(CurvedAnimation(parent: _flingController, curve: Curves.easeIn));
    _flingRotationAnim = Tween<double>(
      begin: _rotation,
      end: direction == SwipeDirection.right ? 0.5 : -0.5,
    ).animate(CurvedAnimation(parent: _flingController, curve: Curves.easeIn));

    _flingController
      ..addListener(_onFlingTick)
      ..forward(from: 0).whenComplete(() {
        _flingController.removeListener(_onFlingTick);
        widget.onSwiped(direction);
      });
  }

  void _flingUp() {
    final h = _screenSize.height == 0 ? 700.0 : _screenSize.height;
    final target = Offset(_drag.dx, -h * 1.3);

    _flingAnim = Tween<Offset>(begin: _drag, end: target)
        .animate(CurvedAnimation(parent: _flingController, curve: Curves.easeIn));
    _flingRotationAnim = Tween<double>(begin: _rotation, end: 0)
        .animate(CurvedAnimation(parent: _flingController, curve: Curves.easeIn));

    _flingController
      ..addListener(_onFlingTick)
      ..forward(from: 0).whenComplete(() {
        _flingController.removeListener(_onFlingTick);
        widget.onSuperlike();
      });
  }

  void _onFlingTick() {
    setState(() => _drag = _flingAnim!.value);
  }

  double get _rotation {
    final base = _screenSize.width == 0 ? 400.0 : _screenSize.width;
    final live = (_drag.dx / base) * 0.55;
    return _flingController.isAnimating && _flingRotationAnim != null
        ? _flingRotationAnim!.value
        : live;
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;
    final p = widget.profile;
    final onlineUsers = ref.watch(onlineUsersProvider).users;
    final presenceMap = ref.watch(presenceProvider);
    final parsedId = int.tryParse(p.id);
    final isLiveOnline = onlineUsers.any((u) => u.id.toString() == p.id) ||
        (parsedId != null && (presenceMap[parsedId] ?? false));
    final isUserOnline = p.isOnline || p.isActive == true || isLiveOnline;
    final photos = p.photos.isNotEmpty
        ? p.photos
        : (p.imageUrl.isNotEmpty ? [p.imageUrl] : <String>[]);
    final currentPhotoUrl = photos.isNotEmpty
        ? photos[_currentPhotoIndex.clamp(0, photos.length - 1)]
        : p.imageUrl;

    final likeOpacity = (_drag.dx / _swipeThreshold).clamp(0.0, 1.0);
    final nopeOpacity = (-_drag.dx / _swipeThreshold).clamp(0.0, 1.0);
    final superOpacity = (-_drag.dy / _superlikeThreshold).clamp(0.0, 1.0);

    final facts = <String>[
      if (p.relationshipGoal.isNotEmpty) p.relationshipGoal.join(', '),
      if (p.job.isNotEmpty) p.job,
    ];
    final factIcons = <IconData>[
      if (p.relationshipGoal.isNotEmpty) Icons.remove_red_eye_outlined,
      if (p.job.isNotEmpty) Icons.work_outline_rounded,
    ];
    final card = Transform.translate(
      offset: _drag,
      child: Transform.rotate(
        angle: _rotation,
        alignment: Alignment.bottomCenter,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            boxShadow: [
              AppColors.softShadow(opacity: widget.isDark ? 0.45 : 0.22, blur: 30),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (currentPhotoUrl.isNotEmpty)
                Image.network(
                  currentPhotoUrl,
                  key: ValueKey(currentPhotoUrl),
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: AppColors.shimmerBase(widget.isDark),
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stack) => Container(
                    color: AppColors.shimmerBase(widget.isDark),
                    child: Icon(Icons.person, size: 80, color: AppColors.textHint(widget.isDark)),
                  ),
                )
              else
                Container(
                  color: AppColors.shimmerBase(widget.isDark),
                  child: Icon(Icons.person, size: 80, color: AppColors.textHint(widget.isDark)),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x33000000), Color(0x00000000), Color(0xE6000000)],
                    stops: [0.0, 0.3, 1.0],
                  ),
                ),
              ),
              if (photos.length > 1)
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            if (_currentPhotoIndex > 0) {
                              setState(() => _currentPhotoIndex--);
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            if (_currentPhotoIndex < photos.length - 1) {
                              setState(() => _currentPhotoIndex++);
                            } else {
                              setState(() => _currentPhotoIndex = 0);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              if (photos.length > 1)
                Positioned(
                  top: 12,
                  left: 14,
                  right: 14,
                  child: Row(
                    children: List.generate(
                      photos.length,
                      (i) => Expanded(
                        child: Container(
                          height: 3.5,
                          margin: EdgeInsets.only(
                            right: i == photos.length - 1 ? 0 : 4,
                          ),
                          decoration: BoxDecoration(
                            color: i == _currentPhotoIndex
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (isUserOnline)
                Positioned(
                  top: photos.length > 1 ? 26 : 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF072615).withValues(alpha: 0.80),
                      borderRadius: AppRadius.circular,
                      border: Border.all(
                        color: const Color(0xFF4ADE80).withValues(alpha: 0.85),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF22C55E).withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4ADE80),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF4ADE80)
                                    .withValues(alpha: 0.8),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        AppSpacing.w6,
                        const AppText(
                          title: 'Online',
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 11.5,
                          color: Color(0xFF4ADE80),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 20,
                right: 76,
                bottom: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (p.likesYou) ...[
                      const _LikesYouBadge(),
                      AppSpacing.h10,
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: AppText(
                            title: p.name,
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.xxl,
                            color: Colors.white,
                            height: 1.0,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        AppSpacing.h8,
                        AppText(
                          title: '${p.age}',
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.xl,
                          color: Colors.white70,
                        ),
                        if (p.isVerified) ...[
                          AppSpacing.w6,
                          const Padding(
                            padding: EdgeInsets.only(bottom: 2),
                            child: Icon(
                              Icons.verified_rounded,
                              color: Color(0xFF1D9BF0),
                              size: 20,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (facts.isNotEmpty) ...[
                      AppSpacing.h8,
                      Wrap(
                        spacing: 0,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (int i = 0; i < facts.length; i++) ...[
                            if (i != 0) const _FactDot(),
                            _FactChip(icon: factIcons[i], label: facts[i]),
                          ],
                        ],
                      ),
                    ],
                    if (p.interests.isNotEmpty) ...[
                      AppSpacing.h8,
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: p.interests.take(3).map((interest) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white30, width: 0.8),
                          ),
                          child: Text(
                            interest,
                            style: const TextStyle(
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: 11,
                              color: Colors.white,
                            ),
                          ),
                        )).toList(),
                      ),
                    ],
                    if (p.heightLabel.isNotEmpty) ...[
                      AppSpacing.h6,
                      _FactChip(icon: Icons.straighten_outlined, label: p.heightLabel),
                    ],
                    if (p.distanceLabel.isNotEmpty || isUserOnline) ...[
                      AppSpacing.h6,
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (p.distanceLabel.isNotEmpty)
                            _FactChip(
                              icon: Icons.location_on_outlined,
                              label: p.distanceLabel,
                            ),
                          if (p.isNearby) const _NearbyBadge(),
                          if (isUserOnline) const _ActiveDot(),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                right: 16,
                bottom: 22,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CardMessageButton(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SendMessageScreen(
                              profile: p,
                              photos: photos,
                            ),
                          ),
                        );
                      },
                    ),
                    AppSpacing.h10,
                    _BoostUpButton(onTap: widget.onTapUp),
                  ],
                ),
              ),
              Positioned(
                top: 44,
                left: 24,
                child: Opacity(
                  opacity: likeOpacity,
                  child: Transform.rotate(
                    angle: -0.35,
                    child: const _StampLabel(label: 'LIKE', color: AppColors.like),
                  ),
                ),
              ),
              Positioned(
                top: 44,
                right: 24,
                child: Opacity(
                  opacity: nopeOpacity,
                  child: Transform.rotate(
                    angle: 0.35,
                    child: const _StampLabel(label: 'NOPE', color: AppColors.nope),
                  ),
                ),
              ),
              Positioned(
                top: 44,
                left: 0,
                right: 0,
                child: Center(
                  child: Opacity(
                    opacity: superOpacity,
                    child: const _StampLabel(
                      label: 'SUPER LIKE',
                      color: Color(0xFF3AB0FF),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!widget.isTop) return card;

    return GestureDetector(
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: card,
    );
  }
}

class _LikesYouBadge extends StatelessWidget {
  const _LikesYouBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: AppColors.goldGradient,
        borderRadius: AppRadius.circular,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppText(
            title: 'Likes you',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.xs,
            color: AppColors.plum,
          ),
          AppSpacing.w2,
          const Icon(Icons.chevron_right_rounded, size: 15, color: AppColors.plum),
        ],
      ),
    );
  }
}

/// NEW: small pill shown when profile.isNearby (distanceKm <= 10).
class _NearbyBadge extends StatelessWidget {
  const _NearbyBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Nearby',
        style: TextStyle(
          fontFamily: AppFonts.urbanistBold,
          fontSize: 11,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// NEW: green dot + "Active now" label, shown when profile.isActive == true.
class _ActiveDot extends StatelessWidget {
  const _ActiveDot();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 8,
          width: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF34D399),
            border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1),
          ),
        ),
        const SizedBox(width: 5),
        const Text(
          'Active now',
          style: TextStyle(
            fontFamily: AppFonts.urbanistBold,
            fontSize: 11.5,
            color: Color(0xFF4ADE80),
          ),
        ),
      ],
    );
  }
}

class _FactChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FactChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: context.screenWidth * 0.65),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.85)),
          AppSpacing.w4,
          Flexible(
            child: AppText(
              title: label,
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.sm,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactDot extends StatelessWidget {
  const _FactDot();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        height: 3,
        width: 3,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.7),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _CardMessageButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CardMessageButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        width: 44,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.gold.withValues(alpha: 0.78),
            width: 1.4,
          ),
          boxShadow: [
            AppColors.primaryGlow(opacity: 0.42, blur: 14),
          ],
        ),
        child: const Icon(
          Icons.chat_bubble_rounded,
          color: AppColors.onPrimary,
          size: AppSizes.iconSm + 1,
        ),
      ),
    );
  }
}

class _BoostUpButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BoostUpButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white),
      ),
    );
  }
}

class _StampLabel extends StatelessWidget {
  final String label;
  final Color color;
  const _StampLabel({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 3),
        borderRadius: BorderRadius.circular(10),
        color: Colors.black.withValues(alpha: 0.15),
      ),
      child: AppText(
        title: label,
        fontFamily: AppFonts.urbanistExtraBold,
        fontSize: AppFontSize.xl,
        color: color,
        letterSpacing: 1.5,
      ),
    );
  }
}