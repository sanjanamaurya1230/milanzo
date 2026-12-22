import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plans_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSubscriptionPromptSheet(
  BuildContext context, {
  required bool isSuperlike,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(profileProvider).value?.isHost == true) {
    return Future.value();
  }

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
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;
    final sheetBg = isDark ? const Color(0xFF141418) : AppColors.bg(false);
    final accent = isSuperlike ? AppColors.gold : AppColors.primary;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.border(false).withValues(alpha: 0.5),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 36,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.border(isDark),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                        borderRadius: AppRadius.md,
                      ),
                      child: Icon(
                        isSuperlike
                            ? Icons.star_rounded
                            : Icons.favorite_rounded,
                        color: accent,
                        size: 22,
                      ),
                    ),
                    AppSpacing.w12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isSuperlike
                                ? 'Out of Super Likes'
                                : 'Daily Like Limit Reached',
                            style: TextStyle(
                              fontFamily: AppFonts.frauncesSemiBold,
                              fontSize: AppFontSize.xl,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ),
                          AppSpacing.h2,
                          Text(
                            'Upgrade to get unlimited likes, Super Likes & chat.',
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistReg,
                              fontSize: AppFontSize.xs,
                              color: AppColors.textSecondary(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppSpacing.h16,
                plansAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => Center(
                    child: TextButton(
                      onPressed: () =>
                          ref.read(plansProvider.notifier).refresh(),
                      child: const Text('Couldn\'t load plans — tap to retry'),
                    ),
                  ),
                  data: (plans) {
                    if (plans.isEmpty) return const SizedBox.shrink();
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < plans.length; i++) ...[
                          if (i > 0) AppSpacing.h10,
                          _PlanRow(
                            plan: plans[i],
                            accent: _planAccent(plans[i].planName),
                            isDark: isDark,
                            onTap: () {
                              Navigator.of(context).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PlanDetailScreen(plan: plans[i]),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    );
                  },
                ),
                AppSpacing.h8,
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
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
          ),
        ),
      ),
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
    final cardBg = isDark ? const Color(0xFF1C1C22) : AppColors.card(false);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.border(false).withValues(alpha: 0.55);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: AppRadius.xl,
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                borderRadius: AppRadius.md,
              ),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: accent,
                size: 20,
              ),
            ),
            AppSpacing.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          plan.planName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.md,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                      ),
                      AppSpacing.w8,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: AppRadius.circular,
                        ),
                        child: Text(
                          'From \u20b9${plan.startingPrice}',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: 11,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.h4,
                  Text(
                    plan.durations.isNotEmpty
                        ? plan.durations
                            .take(3)
                            .map((d) => '${d.label} \u20b9${d.price}')
                            .join('  \u00b7  ')
                        : '${plan.features.length} premium features',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.xs,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            AppSpacing.w8,
            Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }
}
