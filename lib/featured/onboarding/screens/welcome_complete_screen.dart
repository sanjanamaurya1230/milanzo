import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class WelcomeCompleteScreen extends StatefulWidget {
  const WelcomeCompleteScreen({super.key});

  @override
  State<WelcomeCompleteScreen> createState() => _WelcomeCompleteScreenState();
}

class _WelcomeCompleteScreenState extends State<WelcomeCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final Animation<double> _glow = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
  );
  late final Animation<double> _badgeScale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.08, 0.58, curve: Curves.easeOutBack),
  );
  late final Animation<Offset> _titleSlide = Tween<Offset>(
    begin: const Offset(0, 0.14),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.32, 0.76, curve: Curves.easeOutCubic),
    ),
  );
  late final Animation<double> _titleFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.32, 0.76, curve: Curves.easeOut),
  );
  late final Animation<double> _buttonFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.58, 1.0, curve: Curves.easeOut),
  );
  bool _isLoading = false;

  Future<void> _onStartExploring() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      context.go(AppRoutes.bottomNav);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final w = context.screenWidth;
    final h = context.screenHeight;

    final emblemSize = (w * 0.30).clamp(104.0, 136.0);
    final haloSize = emblemSize * 1.45;
    final glowSize = w * 0.70;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.duskGradient
                  : AppColors.splashGradient,
            ),
          ),
          Positioned(
            top: -glowSize * 0.32,
            left: -glowSize * 0.25,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.goldLight.withValues(alpha: isDark ? 0.10 : 0.28),
            ),
          ),
          Positioned(
            top: h * 0.18,
            right: -glowSize * 0.34,
            child: AmbientGlow(
              size: glowSize * 0.9,
              color: AppColors.primaryLight.withValues(
                alpha: isDark ? 0.14 : 0.22,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: AppPadding.screen,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      FadeTransition(
                        opacity: _glow,
                        child: Container(
                          height: haloSize,
                          width: haloSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.goldLight.withValues(alpha: 0.36),
                                AppColors.primaryLight.withValues(alpha: 0.16),
                                AppColors.transparent,
                              ],
                              stops: const [0.35, 0.72, 1.0],
                            ),
                          ),
                        ),
                      ),
                      ScaleTransition(
                        scale: _badgeScale,
                        child: MilanzoEmblemBadge(size: emblemSize),
                      ),
                    ],
                  ),
                  AppSpacing.h24,
                  SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleFade,
                      child: Column(
                        children: [
                          AppText(
                            title: AppStrings.welcomeCompleteTitle,
                            textAlign: TextAlign.center,
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.title,
                            color: AppColors.textPrimary(isDark),
                          ),
                          AppSpacing.h12,
                          IntertwinedHeartsDivider(lineWidth: w * 0.11),
                          AppSpacing.h14,
                          AppText(
                            title: AppStrings.welcomeCompleteSubtitle,
                            textAlign: TextAlign.center,
                            fontFamily: AppFonts.urbanistReg,
                            fontSize: AppFontSize.md,
                            height: 1.5,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: _buttonFade,
                    child: AppButton(
                      label: AppStrings.startExploringLabel,
                      icon: Icons.explore_rounded,
                      isLoading: _isLoading,
                      onPressed: _onStartExploring,
                    ),
                  ),
                  SizedBox(height: h * 0.03),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
