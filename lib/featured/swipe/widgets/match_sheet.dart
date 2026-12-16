import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showMatchCelebrationSheet(
  BuildContext context, {
  required String matchedName,
  required String? matchedImageUrl,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.transparent,
    barrierColor: AppColors.overlay,
    builder: (_) => MatchCelebrationSheet(
      matchedName: matchedName,
      matchedImageUrl: matchedImageUrl,
    ),
  );
}

class MatchCelebrationSheet extends ConsumerStatefulWidget {
  final String matchedName;
  final String? matchedImageUrl;
  const MatchCelebrationSheet({
    super.key,
    required this.matchedName,
    required this.matchedImageUrl,
  });

  @override
  ConsumerState<MatchCelebrationSheet> createState() =>
      _MatchCelebrationSheetState();
}

class _MatchCelebrationSheetState extends ConsumerState<MatchCelebrationSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  late final Animation<double> _scaleAnim =
      Tween<double>(begin: 0.88, end: 1.0).animate(
    CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
  );

  late final Animation<double> _fadeAnim = CurvedAnimation(
    parent: _animController,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    _animController.forward();
    _playSound();
  }

  Future<void> _playSound() async {
    try {
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.play(AssetSource('sounds/ringtone.mp3'));
      Future.delayed(const Duration(seconds: 2), () {
        player.dispose();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final myPhotos = ref.watch(editProfileProvider).photos;
    final myAvatar = myPhotos.firstWhere((p) => p != null, orElse: () => null);
    final w = context.screenWidth;
    final avatarSize = (w * 0.25).clamp(88.0, 106.0);

    return ScaleTransition(
      scale: _scaleAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            w * 0.06,
            14,
            w * 0.06,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          decoration: BoxDecoration(
            gradient: isDark
                ? AppColors.duskGradient
                : AppColors.splashGradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: AppColors.gold.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            boxShadow: [
              AppColors.softShadow(opacity: 0.25, blur: 24),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border(isDark),
                  borderRadius: AppRadius.circular,
                ),
              ),
              AppSpacing.h24,
              SizedBox(
                height: avatarSize + 8,
                width: avatarSize * 2.05,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 0,
                      child: _AvatarCircle(
                        imageUrl: myAvatar,
                        size: avatarSize,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: _AvatarCircle(
                        imageUrl: widget.matchedImageUrl,
                        size: avatarSize,
                      ),
                    ),
                    Container(
                      height: 38,
                      width: 38,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.goldLight,
                          width: 1.5,
                        ),
                        boxShadow: [
                          AppColors.primaryGlow(opacity: 0.4, blur: 12),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.onPrimary,
                        size: AppSizes.iconSm,
                      ),
                    ),
                  ],
                ),
              ),
              AppSpacing.h20,
              AppText(
                title: AppStrings.itsAMatch,
                fontFamily: AppFonts.frauncesSemiBold,
                fontSize: AppFontSize.heading,
                color: AppColors.textPrimary(isDark),
              ),
              AppSpacing.h6,
              AppText(
                title: AppStrings.matchedSubtitle(widget.matchedName),
                textAlign: TextAlign.center,
                fontFamily: AppFonts.urbanistMed,
                fontSize: AppFontSize.md,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.h24,
              AppButton(
                label: AppStrings.sendAMessage,
                icon: Icons.chat_bubble_rounded,
                onPressed: () {
                  ref.read(bottomNavProvider.notifier).select(3);
                  ref.read(chatRoomsProvider.notifier).refresh();
                  ref.read(matchesProvider.notifier).silentRefresh();
                  Navigator.of(context).pop();
                },
              ),
              AppSpacing.h8,
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: AppText(
                  title: AppStrings.keepSwiping,
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  final String? imageUrl;
  final double size;
  const _AvatarCircle({required this.imageUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return Container(
      height: size,
      width: size,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.goldGradient,
        boxShadow: [
          AppColors.goldGlow(opacity: 0.26, blur: 12),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          image: hasImage
              ? DecorationImage(image: NetworkImage(imageUrl!), fit: BoxFit.cover)
              : null,
          color: hasImage ? null : AppColors.darkCard,
        ),
        child: hasImage
            ? null
            : const Icon(
                Icons.person,
                color: AppColors.onPrimary,
                size: 36,
              ),
      ),
    );
  }
}
