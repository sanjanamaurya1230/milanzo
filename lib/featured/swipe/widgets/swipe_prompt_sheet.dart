import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plans_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSubscriptionPromptSheet(
    BuildContext context, {
      required bool isSuperlike,
    }) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SubscriptionPromptSheet(isSuperlike: isSuperlike),
  );
}

class SubscriptionPromptSheet extends ConsumerWidget {
  final bool isSuperlike;
  const SubscriptionPromptSheet({super.key, required this.isSuperlike});

  Color _planAccent(String planName) {
    switch (planName.toLowerCase()) {
      case 'gold':
        return AppColors.gold;
      case 'platinum plus':
      case 'platinum':
        return AppColors.violetLight;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final plansAsync = ref.watch(plansProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.bg(isDark),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  height: 4,
                  width: 40,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: AppColors.border(isDark),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Icon(
                isSuperlike ? Icons.star_rounded : Icons.favorite_rounded,
                color: isSuperlike ? AppColors.gold : AppColors.primary,
                size: 40,
              ),
              AppSpacing.h12,
              Text(
                isSuperlike
                    ? 'You\'re out of Super Likes for today'
                    : 'You\'ve hit today\'s free like limit',
                style: TextStyle(
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.xl,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              AppSpacing.h8,
              Text(
                'Upgrade your plan to get more likes, Super Likes, '
                    'and get seen by more people every day.',
                style: TextStyle(
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                  height: 1.4,
                ),
              ),
              AppSpacing.h20,
              plansAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: TextButton(
                    onPressed: () => ref.read(plansProvider.notifier).refresh(),
                    child: const Text('Couldn\'t load plans — tap to retry'),
                  ),
                ),
                data: (plans) {
                  if (plans.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: [
                      for (final plan in plans) ...[
                        _PlanRow(
                          plan: plan,
                          accent: _planAccent(plan.planName),
                          isDark: isDark,
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PlanDetailScreen(plan: plan),
                              ),
                            );
                          },
                        ),
                        AppSpacing.h10,
                      ],
                    ],
                  );
                },
              ),
              AppSpacing.h8,
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Maybe later',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.sm,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlanRow extends StatelessWidget {
  final Plan plan;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;
  const _PlanRow({
    required this.plan,
    required this.accent,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.card,
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.workspace_premium_rounded, color: accent, size: 20),
            ),
            AppSpacing.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.planName.toUpperCase(),
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistExtraBold,
                      fontSize: AppFontSize.sm,
                      color: AppColors.textPrimary(isDark),
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    '${plan.features.length} features included',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistReg,
                      fontSize: AppFontSize.xs,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '\u20b9${plan.startingPrice}',
              style: TextStyle(
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: accent,
              ),
            ),
            AppSpacing.w4,
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: accent),
          ],
        ),
      ),
    );
  }
}