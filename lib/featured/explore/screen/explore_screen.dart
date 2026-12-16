import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/explore/provider/explore_provider.dart';
import 'package:date_your_love/featured/explore/screen/explore_result_screen.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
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
    final gutter = context.screenWidth * 0.035;
    final goalsAsync = ref.watch(exploreGoalsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: AppPadding.screen,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                     title: 'Explore',
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: AppFontSize.title,
                        color: AppColors.textPrimary(isDark),
                    ),
                    AppSpacing.h4,
                    AppText(
                      title: 'Find people with similar relationship goals',
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: AppFontSize.md,
                        color: AppColors.textSecondary(isDark),
                    ),
                    AppSpacing.h20,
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
                      child: const AppText(title:'Couldn\'t load goals — tap to retry'),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.border(isDark)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 44)),
              ),
            ),
            AppSpacing.h8,
            AppText(
             title: label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
                height: 1.15,
            ),
          ],
        ),
      ),
    );
  }
}