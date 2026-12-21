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
  late int _selectedIndex = widget.plan.durations.length >= 2 ? 1 : 0;

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _onContinue(PlanDuration duration) async {
    final notifier = ref.read(subscriptionProvider.notifier);
    final success = await notifier.subscribeAndPay(widget.plan, duration);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
      AppToast.success(
        context,
        'Successfully Subscribed to ${widget.plan.planName} · ${duration.label}!',
      );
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
    final durations = plan.durations;
    final safeIndex = durations.isEmpty
        ? 0
        : _selectedIndex.clamp(0, durations.length - 1);
    final selectedDuration = durations.isNotEmpty ? durations[safeIndex] : null;

    final activeSub = activeSubAsync.value;
    final isThisPlanActive = activeSub != null && activeSub.planId == plan.planId;
    final isThisDurationActive =
        isThisPlanActive && activeSub.durationId == selectedDuration?.id;

    final baseDailyRate = durations.isEmpty
        ? 0.0
        : durations
            .map((d) => d.perDayPrice)
            .reduce((a, b) => a > b ? a : b);

    final maxDays = durations.isEmpty
        ? 0
        : durations
            .map((d) => d.durationDays)
            .reduce((a, b) => a > b ? a : b);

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
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    _PlanIntroHeader(
                      plan: plan,
                      selectedDuration: selectedDuration,
                      accent: accent,
                      isDark: isDark,
                    ),
                    AppSpacing.h20,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Choose Your Pass',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.lg,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        if (selectedDuration != null)
                          Text(
                            selectedDuration.label,
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: AppFontSize.sm,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                    AppSpacing.h12,
                    if (durations.isEmpty)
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
                    else if (durations.length <= 3)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int i = 0; i < durations.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _DurationCard(
                                duration: durations[i],
                                accent: accent,
                                isDark: isDark,
                                selected: i == safeIndex,
                                badgeText: _badgeForDuration(
                                  durations[i],
                                  index: i,
                                  total: durations.length,
                                  maxDays: maxDays,
                                  baseDailyRate: baseDailyRate,
                                  isActive: isThisPlanActive &&
                                      activeSub.durationId == durations[i].id,
                                ),
                                isActive: isThisPlanActive &&
                                    activeSub.durationId == durations[i].id,
                                savingsPercent:
                                    durations[i].savingsPercent(baseDailyRate),
                                onTap: () => _selectIndex(i),
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      SizedBox(
                        height: 174,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: durations.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final duration = durations[i];
                            final isActiveCard = isThisPlanActive &&
                                activeSub.durationId == duration.id;
                            return SizedBox(
                              width: 132,
                              child: _DurationCard(
                                duration: duration,
                                accent: accent,
                                isDark: isDark,
                                selected: i == safeIndex,
                                badgeText: _badgeForDuration(
                                  duration,
                                  index: i,
                                  total: durations.length,
                                  maxDays: maxDays,
                                  baseDailyRate: baseDailyRate,
                                  isActive: isActiveCard,
                                ),
                                isActive: isActiveCard,
                                savingsPercent:
                                    duration.savingsPercent(baseDailyRate),
                                onTap: () => _selectIndex(i),
                              ),
                            );
                          },
                        ),
                      ),
                    AppSpacing.h24,
                    _FeaturesCard(
                      planName: plan.planName,
                      features: plan.features,
                      accent: accent,
                      isDark: isDark,
                    ),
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
                      : 'Continue · \u20b9${selectedDuration.price}',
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

  String? _badgeForDuration(
    PlanDuration duration, {
    required int index,
    required int total,
    required int maxDays,
    required double baseDailyRate,
    required bool isActive,
  }) {
    if (isActive) return 'ACTIVE';
    if (total > 1 &&
        duration.durationDays == maxDays &&
        duration.savingsPercent(baseDailyRate) > 0) {
      return 'BEST VALUE';
    }
    if (total >= 3 && index == 1) return 'POPULAR';
    return null;
  }
}

class _PlanIntroHeader extends StatelessWidget {
  final Plan plan;
  final PlanDuration? selectedDuration;
  final Color accent;
  final bool isDark;

  const _PlanIntroHeader({
    required this.plan,
    required this.selectedDuration,
    required this.accent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
            borderRadius: AppRadius.circular,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.workspace_premium_rounded, size: 14, color: accent),
              const SizedBox(width: 5),
              Text(
                plan.planName.toUpperCase(),
                style: TextStyle(
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: 11,
                  letterSpacing: 0.8,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.h12,
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                plan.description.isNotEmpty
                    ? plan.description
                    : 'Unlock everything ${plan.planName} has to offer.',
                style: TextStyle(
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.xxl,
                  color: AppColors.textPrimary(isDark),
                  height: 1.28,
                ),
              ),
            ),
            if (selectedDuration != null) ...[
              AppSpacing.w12,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    selectedDuration!.label,
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.xs,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '\u20b9',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.lg,
                            color: accent,
                          ),
                        ),
                        TextSpan(
                          text: '${selectedDuration!.price}',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistExtraBold,
                            fontSize: 32,
                            color: AppColors.textPrimary(isDark),
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: AppColors.card(isDark),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border(isDark)),
              ),
              child: Icon(
                Icons.close_rounded,
                color: AppColors.textPrimary(isDark),
                size: 20,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                planName.toUpperCase(),
                style: TextStyle(
                  fontFamily: AppFonts.urbanistExtraBold,
                  fontSize: AppFontSize.lg,
                  color: AppColors.textPrimary(isDark),
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 38),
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
  final String? badgeText;
  final bool isActive;
  final int savingsPercent;
  final VoidCallback onTap;

  const _DurationCard({
    required this.duration,
    required this.accent,
    required this.isDark,
    required this.selected,
    required this.badgeText,
    required this.isActive,
    required this.savingsPercent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isBestValue = badgeText == 'BEST VALUE';
    final badgeBg = isActive
        ? accent
        : isBestValue
            ? AppColors.gold
            : accent;
    final badgeFg = isBestValue && !isActive ? AppColors.plum : Colors.white;
    final perDay = duration.perDayPrice;
    final perDayText = perDay == perDay.roundToDouble()
        ? '\u20b9${perDay.round()}/day'
        : '\u20b9${perDay.toStringAsFixed(0)}/day';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: Curves.easeOut,
        height: 168,
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: isDark ? 0.16 : 0.08)
              : AppColors.card(isDark),
          borderRadius: AppRadius.xl,
          border: Border.all(
            color: selected ? accent : AppColors.border(isDark),
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: accent.withValues(alpha: isDark ? 0.25 : 0.16),
                blurRadius: 16,
                offset: const Offset(0, 6),
              )
            else
              AppColors.softShadow(opacity: isDark ? 0.25 : 0.06, blur: 10),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: AppRadius.circular,
                ),
                child: Text(
                  badgeText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistExtraBold,
                    fontSize: 9,
                    letterSpacing: 0.5,
                    color: badgeFg,
                  ),
                ),
              )
            else
              const SizedBox(height: 18),
            Text(
              duration.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.sm,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '\u20b9',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.lg,
                        color: selected
                            ? accent
                            : AppColors.textSecondary(isDark),
                      ),
                    ),
                    TextSpan(
                      text: '${duration.price}',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistExtraBold,
                        fontSize: 28,
                        color: AppColors.textPrimary(isDark),
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Column(
              children: [
                Text(
                  perDayText,
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.xs,
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 4),
                if (savingsPercent > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.14),
                      borderRadius: AppRadius.circular,
                    ),
                    child: Text(
                      'Save $savingsPercent%',
                      style: const TextStyle(
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: 10,
                        color: AppColors.success,
                      ),
                    ),
                  )
                else
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 16,
                    color: selected ? accent : AppColors.textHint(isDark),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturesCard extends StatelessWidget {
  final String planName;
  final List<String> features;
  final Color accent;
  final bool isDark;

  const _FeaturesCard({
    required this.planName,
    required this.features,
    required this.accent,
    required this.isDark,
  });

  IconData _iconForFeature(String feature) {
    final lower = feature.toLowerCase();
    if (lower.contains('chat') || lower.contains('message')) {
      return Icons.chat_bubble_rounded;
    }
    if (lower.contains('super like')) {
      return Icons.star_rounded;
    }
    if (lower.contains('like')) {
      return Icons.favorite_rounded;
    }
    if (lower.contains('video') || lower.contains('call')) {
      return Icons.videocam_rounded;
    }
    if (lower.contains('premium') || lower.contains('all')) {
      return Icons.workspace_premium_rounded;
    }
    return Icons.check_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.xl,
        border: Border.all(
          color: AppColors.border(isDark).withValues(alpha: 0.8),
        ),
        boxShadow: [
          AppColors.softShadow(opacity: isDark ? 0.25 : 0.05, blur: 14),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: accent, size: 18),
              AppSpacing.w8,
              Text(
                'Included with $planName',
                style: TextStyle(
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ],
          ),
          AppSpacing.h12,
          for (int i = 0; i < features.length; i++) ...[
            if (i > 0)
              Divider(
                height: 16,
                thickness: 0.6,
                color: AppColors.divider(isDark),
              ),
            Row(
              children: [
                Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _iconForFeature(features[i]),
                    color: accent,
                    size: 16,
                  ),
                ),
                AppSpacing.w12,
                Expanded(
                  child: Text(
                    features[i],
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                ),
                Icon(
                  Icons.check_rounded,
                  color: AppColors.success,
                  size: 18,
                ),
              ],
            ),
          ],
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
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.bg(isDark),
        border: Border(
          top: BorderSide(color: AppColors.divider(isDark), width: 0.8),
        ),
      ),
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
                      style: TextStyle(
                        color: accent,
                        fontFamily: AppFonts.urbanistSemiBold,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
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
