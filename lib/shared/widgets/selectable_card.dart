import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';

enum SelectIndicator { check, radio }

class SelectableCard extends StatelessWidget {
  final String label;
  final String? emoji;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;
  final SelectIndicator indicator;

  const SelectableCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.emoji,
    this.icon,
    this.padding,
    this.indicator = SelectIndicator.check,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseCard = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final baseBorder = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textColor =
    isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final selectedBg = isDark ? Colors.white : AppColors.plum;
    final selectedText = isDark ? AppColors.plum : Colors.white;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.0 : 0.99,
        duration: AppDurations.fast,
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeOut,
          padding: padding ??
              const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: selected ? selectedBg : baseCard,
            borderRadius: AppRadius.circular,
            border: Border.all(
              color: selected ? Colors.transparent : baseBorder,
              width: 1,
            ),
            boxShadow: selected
                ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ]
                : null,
          ),
          child: Row(
            children: [
              if (emoji != null) ...[
                Text(emoji!, style: const TextStyle(fontSize: 20)),
                AppSpacing.w12,
              ] else if (icon != null) ...[
                Icon(
                  icon,
                  size: AppSizes.iconMd,
                  color: selected ? selectedText : textColor.withValues(alpha: 0.7),
                ),
                AppSpacing.w12,
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.md,
                    color: selected ? selectedText : textColor,
                  ),
                ),
              ),
              AppSpacing.w12,
              AnimatedContainer(
                duration: AppDurations.fast,
                height: 24,
                width: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: indicator == SelectIndicator.check && selected
                      ? AppColors.primary
                      : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.primary : baseBorder,
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? (indicator == SelectIndicator.check
                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                    : Center(
                  child: Container(
                    height: 12,
                    width: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                  ),
                ))
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}