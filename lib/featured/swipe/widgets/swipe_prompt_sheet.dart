import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plan_tier_style.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plans_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showSubscriptionPromptSheet(
  BuildContext context, {
  required bool isSuperlike,
  bool fromHome = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(profileProvider).value?.isHost == true) {
    return Future.value();
  }

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SubscriptionPromptSheet(
      isSuperlike: isSuperlike,
      fromHome: fromHome,
    ),
  );
}

class SubscriptionPromptSheet extends ConsumerWidget {
  final bool isSuperlike;
  final bool fromHome;
  const SubscriptionPromptSheet({
    super.key,
    required this.isSuperlike,
    this.fromHome = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final plansAsync = ref.watch(plansProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.76;
    final accent = fromHome
        ? AppColors.gold
        : (isSuperlike ? AppColors.gold : AppColors.primary);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF1E1721), Color(0xFF110D14)]
                : const [Color(0xFFFFFAFC), Color(0xFFFFF1F6)],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(
              color: isDark
                  ? AppColors.gold.withValues(alpha: 0.30)
                  : AppColors.gold.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppColors.primary)
                  .withValues(alpha: isDark ? 0.5 : 0.14),
              blurRadius: 28,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 40,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.22)
                          : AppColors.gold.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: fromHome || isSuperlike
                              ? const [Color(0xFFFFB400), Color(0xFFFFD54F)]
                              : const [Color(0xFFD82E6F), Color(0xFF9C2566)],
                        ),
                        borderRadius: AppRadius.lg,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.32),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        fromHome
                            ? Icons.workspace_premium_rounded
                            : (isSuperlike
                                ? Icons.star_rounded
                                : Icons.favorite_rounded),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    AppSpacing.w12,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fromHome
                                ? 'Milanzo Premium'
                                : (isSuperlike
                                    ? 'Out of Super Likes'
                                    : 'Daily Like Limit Reached'),
                            style: TextStyle(
                              fontFamily: AppFonts.frauncesSemiBold,
                              fontSize: AppFontSize.xl,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ),
                          AppSpacing.h2,
                          Text(
                            'Unlock unlimited likes, Super Likes & priority matches.',
                            style: TextStyle(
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
                            tier: PlanTierStyle.fromName(
                              plans[i].planName,
                              isDark: isDark,
                            ),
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
  final PlanTierStyle tier;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanRow({
    required this.plan,
    required this.tier,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final topFeatures = plan.features.take(2).toList();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tier.cardGradient,
          ),
          borderRadius: AppRadius.xl,
          border: Border.all(
            color: const Color(0xFFFFD66B)
                .withValues(alpha: isDark ? 0.28 : 0.42),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFB300)
                  .withValues(alpha: isDark ? 0.16 : 0.18),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: tier.buttonGradient,
                    ),
                    borderRadius: AppRadius.md,
                    boxShadow: [
                      BoxShadow(
                        color: tier.accent.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    tier.icon,
                    color: Colors.white,
                    size: 22,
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
                              style: const TextStyle(
                                fontFamily: AppFonts.frauncesSemiBold,
                                fontSize: AppFontSize.lg,
                                color: Color(0xFFFFECA8),
                              ),
                            ),
                          ),
                          if (tier.tag != null) ...[
                            AppSpacing.w8,
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: tier.buttonGradient,
                                ),
                                borderRadius: AppRadius.circular,
                              ),
                              child: Text(
                                tier.tag!,
                                style: const TextStyle(
                                  fontFamily: AppFonts.urbanistBold,
                                  fontSize: 9,
                                  letterSpacing: 0.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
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
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
                AppSpacing.w8,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: tier.buttonGradient),
                    borderRadius: AppRadius.circular,
                  ),
                  child: Text(
                    '\u20b9${plan.startingPrice}+',
                    style: const TextStyle(
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: 11.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            if (topFeatures.isNotEmpty) ...[
              AppSpacing.h10,
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: topFeatures
                    .map(
                      (f) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: tier.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            f,
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
