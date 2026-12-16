import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class OptionsLoadingView extends StatelessWidget {
  const OptionsLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.6,
          valueColor: AlwaysStoppedAnimation(AppColors.primary),
          backgroundColor: AppColors.border(isDark),
        ),
      ),
    );
  }
}


class OptionsErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const OptionsErrorView({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.textHint(isDark)),
          AppSpacing.h12,
          AppText(
            title: error.toString(),
            fontFamily: AppFonts.urbanistMed,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
            textAlign: TextAlign.center,
          ),
          AppSpacing.h16,
          AppButton(
            label: 'Retry',
            fullWidth: false,
            variant: AppButtonVariant.outline,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}