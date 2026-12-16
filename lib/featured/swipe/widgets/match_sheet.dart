import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/navbar/provider/bottom_nav_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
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
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.8),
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
  ConsumerState<MatchCelebrationSheet> createState() => _MatchCelebrationSheetState();
}

class _MatchCelebrationSheetState extends ConsumerState<MatchCelebrationSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  late final Animation<double> _scaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
    CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
  );

  late final Animation<double> _fadeAnim = CurvedAnimation(
    parent: _animController,
    curve: Curves.easeIn,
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
    final myPhotos = ref.watch(editProfileProvider).photos;
    final myAvatar = myPhotos.firstWhere((p) => p != null, orElse: () => null);

    return ScaleTransition(
      scale: _scaleAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF3AB0FF)],
                ).createShader(bounds),
                child: const Text(
                  "IT'S A MATCH!",
                  style: TextStyle(
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: 34,
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              AppSpacing.h10,
              Text(
                'You and ${widget.matchedName} liked each other.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppFonts.urbanistMed,
                  fontSize: AppFontSize.md,
                  color: Colors.white70,
                ),
              ),
              AppSpacing.h28,
              SizedBox(
                height: 130,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(left: 40, child: _AvatarCircle(imageUrl: myAvatar)),
                    Positioned(right: 40, child: _AvatarCircle(imageUrl: widget.matchedImageUrl)),
                    Container(
                      height: 48,
                      width: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary,
                            blurRadius: 18,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 24),
                    ),
                  ],
                ),
              ),
              AppSpacing.h32,
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
                  ),
                  onPressed: () {
                    ref.read(bottomNavProvider.notifier).select(3);
                    ref.read(chatRoomsProvider.notifier).refresh();
                    ref.read(matchesProvider.notifier).silentRefresh();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Send a message',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.md,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              AppSpacing.h12,
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Keep Swiping',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.sm,
                    color: Colors.white70,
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

class _AvatarCircle extends StatelessWidget {
  final String? imageUrl;
  const _AvatarCircle({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return Container(
      height: 110,
      width: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        image: hasImage
            ? DecorationImage(image: NetworkImage(imageUrl!), fit: BoxFit.cover)
            : null,
        color: hasImage ? null : Colors.white24,
      ),
      child: hasImage ? null : const Icon(Icons.person, color: Colors.white70, size: 40),
    );
  }
}