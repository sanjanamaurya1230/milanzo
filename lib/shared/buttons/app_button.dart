import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';

enum AppButtonVariant { primary, outline, text, dark }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final double height;
  final IconData? icon;
  final double? width;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = true,
    this.height = AppSizes.buttonHeight,
    this.icon,
    this.width,
  });

  bool get _isInactive => onPressed == null;
  bool get _disabled => onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final child = _content();

    switch (variant) {
      case AppButtonVariant.primary:
        return _wrapper(
          child: Container(
            height: height,
            width: fullWidth ? double.infinity : width,
            decoration: BoxDecoration(
              gradient: _isInactive ? null : AppColors.primaryGradient,
              color: _isInactive
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : null,
              borderRadius: AppRadius.lg,
              boxShadow: _isInactive
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: AppRadius.lg,
                onTap: _disabled ? null : onPressed,
                child: Center(child: child),
              ),
            ),
          ),
        );

      case AppButtonVariant.outline:
        return _wrapper(
          child: SizedBox(
            height: height,
            width: fullWidth ? double.infinity : width,
            child: OutlinedButton(
              onPressed: _disabled ? null : onPressed,
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: _disabled
                      ? AppColors.primary.withValues(alpha: 0.35)
                      : AppColors.primary,
                  width: 1.4,
                ),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
              ),
              child: child,
            ),
          ),
        );

      case AppButtonVariant.dark:
        return _wrapper(
          child: SizedBox(
            height: height,
            width: fullWidth ? double.infinity : width,
            child: ElevatedButton(
              onPressed: _disabled ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.plum,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: AppRadius.lg),
              ),
              child: child,
            ),
          ),
        );

      case AppButtonVariant.text:
        return _wrapper(
          child: TextButton(
            onPressed: _disabled ? null : onPressed,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: child,
          ),
        );
    }
  }

  Widget _wrapper({required Widget child}) => child;

  Widget _content() {
    final textColor = switch (variant) {
      AppButtonVariant.primary => Colors.white,
      AppButtonVariant.dark => Colors.white,
      AppButtonVariant.outline => AppColors.primary,
      AppButtonVariant.text => AppColors.primary,
    };

    if (isLoading) {
      return SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation(textColor),
        ),
      );
    }

    if (icon == null) {
      return Text(
        label,
        style: TextStyle(
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.lg,
          color: textColor,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: textColor, size: AppSizes.iconMd),
        AppSpacing.w8,
        Text(
          label,
          style: TextStyle(
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
            color: textColor,
          ),
        ),
      ],
    );
  }
}
