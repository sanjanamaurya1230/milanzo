import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.iconColor,
    this.backgroundColor,
    this.iconSize = AppSizes.iconMd,
    this.padding = const EdgeInsets.all(10),
    this.onPressed,
  });

  final Color? iconColor;
  final Color? backgroundColor;
  final double iconSize;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      onPressed: onPressed ?? () => context.pop(),
      icon: Icon(
        Icons.arrow_back_ios_new_rounded,
        size: iconSize,
        color: iconColor ?? (isDark ? Colors.white : Colors.black),
      ),
      style: IconButton.styleFrom(
        backgroundColor: backgroundColor ??
            (isDark
                ? AppColors.darkSurface
                : AppColors.lightSurface),
        padding: padding,
      ),
    );
  }
}