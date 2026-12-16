import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';

enum AppToastType { success, error, info }

class AppToast {
  AppToast._();

  static void show(
      BuildContext context,
      String message, {
        AppToastType type = AppToastType.info,
      }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    final (icon, accent) = switch (type) {
      AppToastType.success => (Icons.check_circle_rounded, AppColors.success),
      AppToastType.error => (Icons.error_rounded, AppColors.error),
      AppToastType.info => (Icons.info_rounded, AppColors.violet),
    };

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.plum,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lg,
          side: BorderSide(color: accent.withValues(alpha: 0.4), width: 1),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(icon, color: accent, size: AppSizes.iconMd),
            AppSpacing.w12,
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: Colors.white,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void success(BuildContext context, String message) =>
      show(context, message, type: AppToastType.success);

  static void error(BuildContext context, String message) =>
      show(context, message, type: AppToastType.error);
}