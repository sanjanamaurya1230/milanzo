import 'dart:io';

import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/featured/onboarding/models/selfie_verification_state.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';

class SelfieInstructionsView extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onStart;
  final bool isLoading;

  const SelfieInstructionsView({
    super.key,
    required this.onBack,
    required this.onStart,
    required this.isLoading,
  });

  static const _instructions = [
    (Icons.face_rounded, AppStrings.selfieInstructionFaceVisible),
    (Icons.visibility_rounded, AppStrings.selfieInstructionLookCamera),
    (Icons.wb_sunny_rounded, AppStrings.selfieInstructionLighting),
    (Icons.smartphone_rounded, AppStrings.selfieInstructionEyeLevel),
    (Icons.sentiment_satisfied_alt_rounded, AppStrings.selfieInstructionSmile),
    (Icons.no_accounts_rounded, AppStrings.selfieInstructionNoMask),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 8,
      totalSteps: 10,
      title: AppStrings.selfieVerifyTitle,
      subtitle: AppStrings.selfieInstructionsSubtitle,
      onBack: onBack,
      bottomButton: AppButton(
        label: AppStrings.selfieStartVerificationLabel,
        icon: Icons.camera_alt_rounded,
        isLoading: isLoading,
        onPressed: onStart,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSpacing.h8,
          Container(
            padding: AppPadding.md,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: AppRadius.card,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.32),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primary,
                  size: AppSizes.iconMd,
                ),
                AppSpacing.w10,
                Expanded(
                  child: AppText(
                    title: AppStrings.selfiePrivacyNote,
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.xs,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.h16,
          Container(
            padding: AppPadding.md,
            decoration: BoxDecoration(
              color: AppColors.card(isDark),
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.border(isDark)),
              boxShadow: [
                AppColors.softShadow(opacity: isDark ? 0.24 : 0.06, blur: 16),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  title: AppStrings.selfieInstructionsHeader,
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.gold,
                ),
                AppSpacing.h12,
                ..._instructions.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            item.$1,
                            size: 17,
                            color: AppColors.primary,
                          ),
                        ),
                        AppSpacing.w12,
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: AppText(
                              title: item.$2,
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: AppFontSize.sm,
                              color: AppColors.textPrimary(isDark),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SelfieVerifiedPreviewView extends StatelessWidget {
  final File selfieFile;
  final VoidCallback onBack;
  final VoidCallback onRetake;
  final VoidCallback onContinue;
  final bool isContinuing;

  const SelfieVerifiedPreviewView({
    super.key,
    required this.selfieFile,
    required this.onBack,
    required this.onRetake,
    required this.onContinue,
    required this.isContinuing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 8,
      totalSteps: 10,
      title: AppStrings.selfieVerifiedTitle,
      subtitle: AppStrings.selfieVerifiedBody,
      onBack: onBack,
      bottomButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: AppStrings.continueLabel,
            isLoading: isContinuing,
            onPressed: onContinue,
          ),
          AppSpacing.h10,
          AppButton(
            label: AppStrings.selfieRetakeLabel,
            variant: AppButtonVariant.outline,
            onPressed: isContinuing ? null : onRetake,
          ),
        ],
      ),
      child: Column(
        children: [
          AppSpacing.h16,
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: 220,
                height: 270,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.card,
                  border: Border.all(color: AppColors.success, width: 2.5),
                  image: DecorationImage(
                    image: FileImage(selfieFile),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    borderRadius: AppRadius.circular,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        color: AppColors.onPrimary,
                        size: 16,
                      ),
                      AppSpacing.w6,
                      AppText(
                        title: AppStrings.selfieVerifiedLabel,
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.xs,
                        color: AppColors.onPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          AppSpacing.h20,
          Container(
            width: double.infinity,
            padding: AppPadding.md,
            decoration: BoxDecoration(
              color: AppColors.surface(isDark),
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.border(isDark)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.visibility_off_rounded,
                  color: AppColors.gold,
                  size: AppSizes.iconMd,
                ),
                AppSpacing.w10,
                Expanded(
                  child: AppText(
                    title: AppStrings.selfiePrivacyNote,
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.xs,
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SelfieStepProgressPills extends StatelessWidget {
  final SelfieLivenessStep currentStep;

  const SelfieStepProgressPills({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    const steps = [
      SelfieLivenessStep.alignStraight,
      SelfieLivenessStep.turnLeft,
      SelfieLivenessStep.turnRight,
      SelfieLivenessStep.smile,
      SelfieLivenessStep.blink,
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: steps.map((step) {
        final isDone = currentStep.index > step.index;
        final isActive = currentStep == step;
        return AnimatedContainer(
          duration: AppDurations.fast,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 26 : 10,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: AppRadius.circular,
            color: isDone
                ? AppColors.success
                : (isActive
                    ? AppColors.gold
                    : AppColors.onPrimary.withValues(alpha: 0.3)),
          ),
        );
      }).toList(),
    );
  }
}
