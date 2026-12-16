import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/chat/model/chat_theme.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ChatThemePickerSheet extends ConsumerWidget {
  final bool isDark;
  const ChatThemePickerSheet({super.key, required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(chatThemeProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(
              title: 'Chat Theme',
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.md,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h4,
            AppText(
              title: 'Only visible on your device',
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.xs,
              color: AppColors.textHint(isDark),
            ),
            AppSpacing.h16,
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.85,
              children: ChatThemes.all.map((theme) {
                final isSelected = theme.id == selected;
                return GestureDetector(
                  onTap: () {
                    ref.read(chatThemeProvider.notifier).setTheme(theme.id);
                    Navigator.of(context).pop();
                  },
                  child: Column(
                    children: [
                      Container(
                        height: 56,
                        width: 56,
                        decoration: BoxDecoration(
                          color: theme.swatchColor(isDark).withOpacity(0.18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.primary : AppColors.border(isDark),
                            width: isSelected ? 2.5 : 1,
                          ),
                        ),
                        child: Icon(theme.icon, color: theme.swatchColor(isDark), size: 22),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        theme.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.xs,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}