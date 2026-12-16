import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


const String _kCoupleBackgroundUrl =
    'https://i.pinimg.com/736x/06/29/a9/0629a9318aba450ace74aa2fa4dbd7e6.jpg';

class WelcomeCompleteScreen extends StatefulWidget {
  const WelcomeCompleteScreen({super.key});

  @override
  State<WelcomeCompleteScreen> createState() => _WelcomeCompleteScreenState();
}

class _WelcomeCompleteScreenState extends State<WelcomeCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();

  late final Animation<double> _glow = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
  );
  late final Animation<double> _badgeScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.1, 0.55, curve: Curves.elasticOut),
  );
  late final Animation<Offset> _titleSlide = Tween<Offset>(
    begin: const Offset(0, 0.15),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
  ));
  late final Animation<double> _titleFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
  );
  late final Animation<double> _buttonFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.duskStart,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            _kCoupleBackgroundUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const DecoratedBox(decoration: BoxDecoration(gradient: AppColors.duskGradient));
            },
            errorBuilder: (context, error, stack) =>
            const DecoratedBox(decoration: BoxDecoration(gradient: AppColors.duskGradient)),
          ),

          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x33000000),
                  Color(0xCC000000),
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),

          FadeTransition(
            opacity: _glow,
            child: Align(
              alignment: const Alignment(0, -0.35),
              child: Container(
                height: 420,
                width: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.22),
                      AppColors.gradientEnd.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: AppPadding.screen,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 3),
                  ScaleTransition(
                    scale: _badgeScale,
                    child: Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        gradient: AppColors.auroraGradient,
                        shape: BoxShape.circle,
                        boxShadow: [AppColors.primaryGlow(opacity: 0.5, blur: 30)],
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 46,
                      ),
                    ),
                  ),
                  AppSpacing.h32,
                  SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleFade,
                      child: const AppText(
                       title:  'You\'re all set!',
                        textAlign: TextAlign.center,
                          fontFamily: AppFonts.frauncesSemiBold,
                          fontSize: AppFontSize.display,
                          color: Colors.white,
                      ),
                    ),
                  ),
                  AppSpacing.h12,
                  FadeTransition(
                    opacity: _titleFade,
                    child: AppText(
                      title: 'Your profile is live. Real connections\nare waiting on the other side.',
                        fontSize: AppFontSize.md,
                        height: 1.5,
                        color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const Spacer(flex: 4),
                  FadeTransition(
                    opacity: _buttonFade,
                    child: AppButton(
                      label: 'Start Exploring',
                      icon: Icons.explore_rounded,
                      onPressed: () => context.go(AppRoutes.bottomNav),
                    ),
                  ),
                  AppSpacing.h16,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}