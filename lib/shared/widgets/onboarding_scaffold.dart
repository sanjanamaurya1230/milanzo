import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_progress_bar.dart';
import 'package:flutter/material.dart';

class OnboardingScaffold extends StatelessWidget {
  final int step;
  final int totalSteps;
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget bottomButton;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  const OnboardingScaffold({
    super.key,
    required this.step,
    required this.totalSteps,
    required this.title,
    this.subtitle,
    required this.child,
    required this.bottomButton,
    this.onBack,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = AppColors.textPrimary(isDark);
    final subTextColor = AppColors.textSecondary(isDark);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: AppPadding.screen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: onBack,
                        icon: Icon(Icons.arrow_back_ios_new_rounded,
                            color: textColor, size: AppSizes.iconMd),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surface(isDark),
                          padding: const EdgeInsets.all(10),
                        ),
                      ),
                      const Spacer(),
                      if (onSkip != null)
                        TextButton(
                          onPressed: onSkip,
                          child: AppText(
                            title:  '',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.md,
                            color: subTextColor,
                          ),
                        ),
                    ],
                  ),
                  AppSpacing.h16,
                  OnboardingProgressBar(totalSteps: totalSteps, currentStep: step),
                  AppSpacing.h24,
                  AppText(
                    title:  title,
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: AppFontSize.title,
                    height: 1.15,
                    color: textColor,
                  ),
                  if (subtitle != null) ...[
                    AppSpacing.h8,
                    AppText(
                      title:  subtitle!,
                      fontFamily: AppFonts.urbanistReg,
                      fontSize: AppFontSize.md,
                      color: subTextColor,
                      height: 1.4,
                    ),
                  ],
                ],
              ),
            ),
            AppSpacing.h16,
            Expanded(
              child: SingleChildScrollView(
                padding: AppPadding.horizontal,
                child: child,
              ),
            ),
            Padding(
              padding: AppPadding.screen,
              child: bottomButton,
            ),
          ],
        ),
      ),
    );
  }
}