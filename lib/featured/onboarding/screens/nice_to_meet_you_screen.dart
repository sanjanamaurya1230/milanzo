import 'dart:async';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


class NiceToMeetYouScreen extends StatefulWidget {
  const NiceToMeetYouScreen({super.key});

  @override
  State<NiceToMeetYouScreen> createState() => _NiceToMeetYouScreenState();
}

class _NiceToMeetYouScreenState extends State<NiceToMeetYouScreen>
    with SingleTickerProviderStateMixin {

  static const LinearGradient _warmGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.primaryDark,
      Color(0xFF3D0B14),
      AppColors.plum,
    ],
    stops: [0.0, 0.55, 1.0],
  );

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _blobFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
  );
  late final Animation<double> _ringScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
  );
  late final Animation<double> _titleFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
  );
  late final Animation<double> _subFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2400), () {
      if (mounted) context.push(AppRoutes.height);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(decoration: BoxDecoration(gradient: _warmGradient)),

          FadeTransition(
            opacity: _blobFade,
            child: Stack(
              children: [
                Positioned(
                  top: -100,
                  left: -80,
                  child: _Blob(size: 320, color: AppColors.primaryLight.withValues(alpha: 0.35)),
                ),
                Positioned(
                  bottom: -120,
                  right: -100,
                  child: _Blob(size: 380, color: AppColors.gold.withValues(alpha: 0.20)),
                ),
                Positioned(
                  bottom: 140,
                  left: -60,
                  child: _Blob(size: 220, color: AppColors.primary.withValues(alpha: 0.30)),
                ),
              ],
            ),
          ),

          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ScaleTransition(
                    scale: _ringScale,
                    child: Container(
                      height: 120,
                      width: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGradient,
                        boxShadow: [AppColors.primaryGlow(opacity: 0.45, blur: 32)],
                      ),
                      child: const Icon(
                        Icons.emoji_emotions_rounded,
                        color: Colors.white,
                        size: 54,
                      ),
                    ),
                  ),
                  AppSpacing.h32,
                  FadeTransition(
                    opacity: _titleFade,
                    child: const AppText(
                      title: 'So nice to\nmeet you!',
                      textAlign: TextAlign.center,
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: AppFontSize.title,
                        height: 1.15,
                        color: Colors.white,
                    ),
                  ),
                  AppSpacing.h12,
                  FadeTransition(
                    opacity: _subFade,
                    child: AppText(
                     title:  'Let\'s finish setting up your profile',
                        fontFamily: AppFonts.urbanistMed,
                        fontSize: AppFontSize.md,
                        color: Colors.white.withValues(alpha: 0.8),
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
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}