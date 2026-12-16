import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:flutter/material.dart';


class OnboardingProgressBar extends StatelessWidget {
  final int totalSteps;
  final int currentStep; // 1-indexed

  const OnboardingProgressBar({
    super.key,
    required this.totalSteps,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Row(
      children: List.generate(totalSteps, (index) {
        final filled = index < currentStep;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 6),
            child: AnimatedContainer(
              duration: AppDurations.normal,
              curve: Curves.easeOut,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: AppRadius.circular,
                gradient: filled ? AppColors.primaryGradient : null,
                color: filled ? null : trackColor,
              ),
            ),
          ),
        );
      }),
    );
  }
}
