import 'dart:async';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_options_provider.dart';
import 'package:date_your_love/featured/splash/provider/update_location_provider.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _entranceController,
    curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
  );

  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _entranceController,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );

  late final Animation<double> _textFade = CurvedAnimation(
    parent: _entranceController,
    curve: const Interval(0.35, 0.9, curve: Curves.easeOut),
  );

  late final Animation<Offset> _textSlide =
      Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _entranceController,
          curve: const Interval(0.35, 0.95, curve: Curves.easeOutCubic),
        ),
      );

  late final Animation<double> _pulseScale = Tween<double>(
    begin: 0.94,
    end: 1.08,
  ).animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _entranceController.forward();
    ref.read(onboardingOptionsProvider);

    _navTimer = Timer(AppDurations.splash, () {
      if (!mounted) return;
      final loggedIn = LocalStorage.isLoggedIn();
      if (loggedIn) {
        ref.read(locationSyncProvider.notifier).syncCurrentLocation();
      }
      context.go(loggedIn ? AppRoutes.bottomNav : AppRoutes.login);
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.screenWidth;
    final h = context.screenHeight;

    final logoSize = (w * 0.32).clamp(108.0, 144.0);
    final haloSize = logoSize * 1.28;
    final topGlowSize = w * 0.72;
    final sideGlowSize = w * 0.66;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.transparent,
      ),
      child: Scaffold(
        body: Stack(
          children: [
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppColors.splashGradient,
              ),
            ),
            Positioned(
              top: -topGlowSize * 0.32,
              left: -topGlowSize * 0.25,
              child: AmbientGlow(
                size: topGlowSize,
                color: AppColors.goldLight.withValues(alpha: 0.30),
              ),
            ),
            Positioned(
              top: h * 0.16,
              right: -sideGlowSize * 0.34,
              child: AmbientGlow(
                size: sideGlowSize,
                color: AppColors.primaryLight.withValues(alpha: 0.22),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomSilkWave(height: h * 0.17),
            ),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ScaleTransition(
                          scale: _pulseScale,
                          child: Container(
                            width: haloSize,
                            height: haloSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.goldLight.withValues(alpha: 0.42),
                                  AppColors.primaryLight.withValues(
                                    alpha: 0.16,
                                  ),
                                  AppColors.transparent,
                                ],
                                stops: const [0.35, 0.72, 1.0],
                              ),
                            ),
                          ),
                        ),
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: MilanzoLogoBadge(size: logoSize),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSpacing.h24,
                  FadeTransition(
                    opacity: _textFade,
                    child: SlideTransition(
                      position: _textSlide,
                      child: Column(
                        children: [
                          AppText(
                            title: AppStrings.appName,
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.title,
                            color: AppColors.lightTextPrimary,
                            letterSpacing: 0.4,
                            height: 1.1,
                          ),
                          AppSpacing.h10,
                          const _TaglineRow(),
                          AppSpacing.h14,
                          IntertwinedHeartsDivider(lineWidth: w * 0.11),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  FadeTransition(
                    opacity: _textFade,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: h * 0.042),
                      child: PulsingDots(
                        controller: _pulseController,
                        dotSize: (w * 0.02).clamp(6.0, 9.0),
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

class _TaglineRow extends StatelessWidget {
  const _TaglineRow();

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      fontFamily: AppFonts.urbanistMed,
      fontSize: AppFontSize.sm,
      color: AppColors.lightTextSecondary,
      letterSpacing: 0.3,
    );
    const dotStyle = TextStyle(
      fontFamily: AppFonts.urbanistSemiBold,
      fontSize: AppFontSize.sm,
      color: AppColors.primary,
    );

    return RichText(
      textAlign: TextAlign.center,
      text: const TextSpan(
        style: textStyle,
        children: [
          TextSpan(text: AppStrings.taglineConnect),
          TextSpan(text: AppStrings.taglineSeparator, style: dotStyle),
          TextSpan(text: AppStrings.taglineChat),
          TextSpan(text: AppStrings.taglineSeparator, style: dotStyle),
          TextSpan(text: AppStrings.taglineForever),
        ],
      ),
    );
  }
}
