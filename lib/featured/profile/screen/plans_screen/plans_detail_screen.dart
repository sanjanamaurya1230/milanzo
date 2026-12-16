import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/subscription_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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

class PlanDetailScreen extends ConsumerStatefulWidget {
  final Plan plan;
  const PlanDetailScreen({super.key, required this.plan});

  @override
  ConsumerState<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends ConsumerState<PlanDetailScreen> {
  int _selectedIndex = 0;
  late final PageController _pageController =
  PageController(viewportFraction: 0.52);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
    _pageController.animateToPage(
      index,
      duration: AppDurations.normal,
      curve: Curves.easeOut,
    );
  }

  Future<void> _onContinue(PlanDuration duration) async {
    final notifier = ref.read(subscriptionProvider.notifier);
    final success = await notifier.subscribeAndPay(widget.plan, duration);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      AppToast.success(context, 'Successfully Subscribed to ${widget.plan.planName} · ${duration.label}!');
    } else {
      final error = ref.read(subscriptionProvider).errorMessage;
      AppToast.error(context, error ?? 'Payment could not be completed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final subscribeState = ref.watch(subscriptionProvider);
    final activeSubAsync = ref.watch(activeSubscriptionProvider);
    final plan = widget.plan;
    final accent = _planAccent(plan.planName);
    final selectedDuration =
    plan.durations.isNotEmpty ? plan.durations[_selectedIndex] : null;

    final activeSub = activeSubAsync.value;
    final isThisPlanActive = activeSub != null && activeSub.planId == plan.planId;
    final isThisDurationActive =
        isThisPlanActive && activeSub.durationId == selectedDuration?.id;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              planName: plan.planName,
              accent: accent,
              isDark: isDark,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSpacing.h8,
                    if (activeSub != null) ...[
                      _ActivePlanBanner(
                        isDark: isDark,
                        accent: accent,
                        planName: activeSub.planName,
                        durationLabel: activeSub.durationLabel,
                        expiresAt: activeSub.expiresAt,
                        isCurrentPlan: isThisPlanActive,
                      ),
                      AppSpacing.h16,
                    ],
                    Text(
                      plan.description.isNotEmpty
                          ? plan.description
                          : 'Unlock everything ${plan.planName} has to offer.',
                      style: TextStyle(
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: AppFontSize.xxl,
                        color: AppColors.textPrimary(isDark),
                        height: 1.25,
                      ),
                    ),
                    AppSpacing.h20,
                    Text(
                      'Select a Plan',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: AppFontSize.md,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                    AppSpacing.h12,
                    if (plan.durations.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No durations available for this plan right now.',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: AppFontSize.sm,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 148,
                        child: PageView.builder(
                          controller: _pageController,
                          itemCount: plan.durations.length,
                          onPageChanged: (i) => setState(() => _selectedIndex = i),
                          itemBuilder: (context, i) {
                            final duration = plan.durations[i];
                            final isActiveCard = isThisPlanActive &&
                                activeSub.durationId == duration.id;
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: _DurationCard(
                                duration: duration,
                                accent: accent,
                                isDark: isDark,
                                selected: i == _selectedIndex,
                                isPopular: i == 0,
                                isActive: isActiveCard,
                                onTap: () => _selectIndex(i),
                              ),
                            );
                          },
                        ),
                      ),
                    if (plan.durations.length > 1) ...[
                      AppSpacing.h12,
                      _PageDots(
                        count: plan.durations.length,
                        selected: _selectedIndex,
                        accent: accent,
                        isDark: isDark,
                      ),
                    ],
                    AppSpacing.h20,
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border(isDark)),
                        borderRadius: AppRadius.circular,
                      ),
                      child: Text(
                        'Included with ${plan.planName}',
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistSemiBold,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                    ),
                    AppSpacing.h14,
                    for (final feature in plan.features)
                      _FeatureRow(label: feature, accent: accent, isDark: isDark),
                    AppSpacing.h16,
                  ],
                ),
              ),
            ),
            _BottomCta(
              isDark: isDark,
              accent: accent,
              isLoading: subscribeState.isBusy,
              isCurrentActiveDuration: isThisDurationActive,
              label: isThisDurationActive
                  ? 'Currently Active'
                  : selectedDuration == null
                  ? 'Continue'
                  : 'Continue for \u20b9${selectedDuration.price} total',
              onTap: (selectedDuration == null ||
                  subscribeState.isBusy ||
                  isThisDurationActive)
                  ? null
                  : () => _onContinue(selectedDuration),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivePlanBanner extends StatelessWidget {
  final bool isDark;
  final Color accent;
  final String planName;
  final String durationLabel;
  final DateTime expiresAt;
  final bool isCurrentPlan;
  const _ActivePlanBanner({
    required this.isDark,
    required this.accent,
    required this.planName,
    required this.durationLabel,
    required this.expiresAt,
    required this.isCurrentPlan,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('d MMM yyyy').format(expiresAt);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: AppRadius.card,
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.workspace_premium_rounded, color: accent, size: 20),
          AppSpacing.w10,
          Expanded(
            child: Text(
              isCurrentPlan
                  ? 'You\'re on $planName ($durationLabel) — active until $dateStr'
                  : 'You currently have $planName active until $dateStr. Subscribing here will replace it.',
              style: TextStyle(
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.xs,
                color: AppColors.textPrimary(isDark),
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String planName;
  final Color accent;
  final bool isDark;
  final VoidCallback onClose;
  const _Header({
    required this.planName,
    required this.accent,
    required this.isDark,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Icon(Icons.close_rounded, color: AppColors.textPrimary(isDark), size: 24),
          ),
          Expanded(
            child: Center(
              child: Text(
                planName.toUpperCase(),
                style: TextStyle(
                  fontFamily: AppFonts.urbanistExtraBold,
                  fontSize: AppFontSize.lg,
                  color: accent,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}

class _DurationCard extends StatelessWidget {
  final PlanDuration duration;
  final Color accent;
  final bool isDark;
  final bool selected;
  final bool isPopular;
  final bool isActive;
  final VoidCallback onTap;

  const _DurationCard({
    required this.duration,
    required this.accent,
    required this.isDark,
    required this.selected,
    required this.isPopular,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.lg,
          border: Border.all(
            color: selected ? accent : AppColors.border(isDark),
            width: selected ? 1.6 : 1,
          ),
          boxShadow: [AppColors.softShadow(opacity: isDark ? 0.3 : 0.08)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (isActive)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 6,
                          width: 6,
                          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Active',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.xs,
                            color: accent,
                          ),
                        ),
                      ],
                    )
                  else if (isPopular)
                    Text(
                      'Popular',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.xs,
                        color: accent,
                      ),
                    ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: accent),
                ],
              ),
            ),
            AppSpacing.h10,
            Text(
              duration.label,
              style: TextStyle(
                fontFamily: AppFonts.urbanistExtraBold,
                fontSize: AppFontSize.lg,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            const Spacer(),
            Text(
              '\u20b9${duration.perWeekPrice.toStringAsFixed(2)}/wk',
              style: TextStyle(
                fontFamily: AppFonts.urbanistMed,
                fontSize: AppFontSize.xs,
                color: AppColors.textSecondary(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  final int count;
  final int selected;
  final Color accent;
  final bool isDark;
  const _PageDots({
    required this.count,
    required this.selected,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == selected;
        return AnimatedContainer(
          duration: AppDurations.fast,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 6,
          width: isActive ? 18 : 6,
          decoration: BoxDecoration(
            color: isActive ? accent : AppColors.border(isDark),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String label;
  final Color accent;
  final bool isDark;
  const _FeatureRow({required this.label, required this.accent, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(Icons.check_rounded, color: accent, size: 18),
          AppSpacing.w12,
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppFonts.urbanistMed,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomCta extends StatelessWidget {
  final bool isDark;
  final Color accent;
  final bool isLoading;
  final bool isCurrentActiveDuration;
  final String label;
  final VoidCallback? onTap;
  const _BottomCta({
    required this.isDark,
    required this.accent,
    required this.isLoading,
    required this.isCurrentActiveDuration,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        children: [
          if (!isCurrentActiveDuration)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistReg,
                    fontSize: AppFontSize.xs,
                    color: AppColors.textSecondary(isDark),
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(
                      text: 'By tapping Continue, you will be charged, your '
                          'subscription will auto-renew for the same price and '
                          'duration until you cancel, and you agree to our ',
                    ),
                    TextSpan(
                      text: 'Terms',
                      style: TextStyle(color: accent, fontFamily: AppFonts.urbanistSemiBold),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          AppButton(
            label: label,
            isLoading: isLoading,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}