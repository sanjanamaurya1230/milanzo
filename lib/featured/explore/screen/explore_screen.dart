import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/explore/provider/explore_provider.dart';
import 'package:date_your_love/featured/explore/screen/explore_result_screen.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  static String _emojiForGoal(String title) {
    final t = title.toLowerCase();
    if (t.contains('long-term')) return '🌷';
    if (t.contains('short-term')) return '🍭';
    if (t.contains('friend')) return '🤝';
    if (t.contains('hangout')) return '☕';
    if (t.contains('casual')) return '🎈';
    if (t.contains('figuring')) return '🧭';
    if (t.contains("we'll see") || t.contains('feeling')) return '🌙';
    return '💞';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final w = context.screenWidth;
    final gutter = w * 0.035;
    final glowSize = w * 0.65;
    final emblemSize = (w * 0.11).clamp(38.0, 46.0);
    final goalsAsync = ref.watch(exploreGoalsProvider);

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.duskGradient
                  : AppColors.splashGradient,
            ),
          ),
          Positioned(
            top: -glowSize * 0.35,
            right: -glowSize * 0.28,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.goldLight.withValues(alpha: isDark ? 0.08 : 0.24),
            ),
          ),
          Positioned(
            bottom: -glowSize * 0.3,
            left: -glowSize * 0.3,
            child: AmbientGlow(
              size: glowSize,
              color: AppColors.primaryLight.withValues(
                alpha: isDark ? 0.12 : 0.18,
              ),
            ),
          ),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: AppPadding.screen,
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (Navigator.of(context).canPop()) ...[
                              InkWell(
                                onTap: () => Navigator.of(context).pop(),
                                borderRadius: AppRadius.circular,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface(isDark)
                                        .withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.border(isDark),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 18,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                ),
                              ),
                              AppSpacing.w12,
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    title: AppStrings.exploreTitle,
                                    fontFamily: AppFonts.frauncesSemiBold,
                                    fontSize: AppFontSize.title,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                  AppSpacing.h4,
                                  AppText(
                                    title: AppStrings.exploreSubtitle,
                                    fontFamily: AppFonts.urbanistReg,
                                    fontSize: AppFontSize.md,
                                    color: AppColors.textSecondary(isDark),
                                  ),
                                ],
                              ),
                            ),
                            AppSpacing.w12,
                            MilanzoEmblemBadge(size: emblemSize),
                          ],
                        ),
                        AppSpacing.h16,
                        Container(
                          height: 1,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.gold.withValues(alpha: 0.45),
                                AppColors.primary.withValues(alpha: 0.20),
                                AppColors.transparent,
                              ],
                            ),
                          ),
                        ),
                        AppSpacing.h8,
                      ],
                    ),
                  ),
                ),
                goalsAsync.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (error, _) => SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: TextButton(
                          onPressed: () => ref.invalidate(exploreGoalsProvider),
                          child: const AppText(title: AppStrings.exploreErrorRetry),
                        ),
                      ),
                    ),
                  ),
                  data: (goals) {
                    if (goals.isEmpty) {
                      return const SliverToBoxAdapter(child: SizedBox.shrink());
                    }
                    return SliverPadding(
                      padding: AppPadding.horizontal,
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: gutter,
                          crossAxisSpacing: gutter,
                          childAspectRatio: 0.92,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final goal = goals[index];
                            return _GoalCard(
                              emoji: _emojiForGoal(goal.title),
                              label: goal.title,
                              isDark: isDark,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ExploreSwipeScreen(
                                    goalId: goal.id,
                                    goalLabel: goal.title,
                                  ),
                                ),
                              ),
                            );
                          },
                          childCount: goals.length,
                        ),
                      ),
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final String emoji;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _GoalCard({
    required this.emoji,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final haloSize = (context.screenWidth * 0.19).clamp(68.0, 82.0);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppPadding.md,
        decoration: BoxDecoration(
          color: AppColors.card(isDark).withValues(alpha: isDark ? 0.92 : 0.94),
          borderRadius: AppRadius.card,
          border: Border.all(
            color: AppColors.gold.withValues(alpha: isDark ? 0.24 : 0.34),
          ),
          boxShadow: [
            AppColors.softShadow(opacity: isDark ? 0.30 : 0.08, blur: 18),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                child: Container(
                  width: haloSize,
                  height: haloSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.primaryLight.withValues(alpha: 0.18),
                        AppColors.goldLight.withValues(alpha: 0.12),
                        AppColors.transparent,
                      ],
                    ),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 40)),
                ),
              ),
            ),
            AppSpacing.h8,
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AppText(
                    title: label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
                    height: 1.15,
                  ),
                ),
                AppSpacing.w6,
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary.withValues(
                      alpha: isDark ? 0.18 : 0.10,
                    ),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}