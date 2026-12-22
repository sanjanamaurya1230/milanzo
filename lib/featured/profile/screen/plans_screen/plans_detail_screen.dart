import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/subscription_provider.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plan_tier_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
    final tier = PlanTierStyle.fromName(plan.planName, isDark: isDark);
    final accent = tier.accent;
    final durations = plan.durations;
    final safeIndex =
        durations.isEmpty ? 0 : _selectedIndex.clamp(0, durations.length - 1);
    final selectedDuration = durations.isNotEmpty ? durations[safeIndex] : null;

    final activeSub = activeSubAsync.value;
    final isThisPlanActive =
        activeSub != null && activeSub.planId == plan.planId;
    final isThisDurationActive =
        isThisPlanActive && activeSub.durationId == selectedDuration?.id;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              planName: plan.planName,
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
                      tier: tier,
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
                                tier: tier,
                                isDark: isDark,
                                selected: i == safeIndex,
                                isActive: isThisPlanActive &&
                                    activeSub.durationId == durations[i].id,
                                onTap: () => _selectIndex(i),
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      SizedBox(
                        height: 152,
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
                                tier: tier,
                                isDark: isDark,
                                selected: i == safeIndex,
                                isActive: isActiveCard,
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
                      tier: tier,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
            _BottomCta(
              isDark: isDark,
              tier: tier,
              isLoading: subscribeState.isBusy,
              isCurrentActiveDuration: isThisDurationActive,
              label: isThisDurationActive
                  ? 'Currently Active'
                  : selectedDuration == null
                      ? 'Continue'
                      : 'Subscribe · \u20b9${selectedDuration.price}',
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

class _PlanIntroHeader extends StatelessWidget {
  final Plan plan;
  final PlanDuration? selectedDuration;
  final PlanTierStyle tier;
  final bool isDark;

  const _PlanIntroHeader({
    required this.plan,
    required this.selectedDuration,
    required this.tier,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tier.cardGradient,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFFFD66B).withValues(alpha: isDark ? 0.28 : 0.42),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFB300)
                .withValues(alpha: isDark ? 0.18 : 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            Positioned(
              right: -12,
              bottom: -14,
              child: Transform.rotate(
                angle: -0.22,
                child: Icon(
                  tier.icon,
                  size: 132,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: tier.titleGradient,
                        ).createShader(bounds),
                        child: Icon(tier.icon, size: 22, color: Colors.white),
                      ),
                      AppSpacing.w8,
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: tier.titleGradient,
                        ).createShader(bounds),
                        child: Text(
                          plan.planName.toUpperCase(),
                          style: const TextStyle(
                            fontFamily: AppFonts.urbanistExtraBold,
                            fontSize: 13,
                            letterSpacing: 1.0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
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
                            fontSize: AppFontSize.xl,
                            color: Colors.white.withValues(alpha: 0.94),
                            height: 1.3,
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
                                color: Colors.white.withValues(alpha: 0.78),
                              ),
                            ),
                            Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: '\u20b9',
                                    style: TextStyle(
                                      fontFamily: AppFonts.urbanistBold,
                                      fontSize: AppFontSize.lg,
                                      color: Color(0xFFFFD66B),
                                    ),
                                  ),
                                  TextSpan(
                                    text: '${selectedDuration!.price}',
                                    style: const TextStyle(
                                      fontFamily: AppFonts.urbanistExtraBold,
                                      fontSize: 30,
                                      color: Colors.white,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivePlanBanner extends StatelessWidget {
  final bool isDark;
  final String planName;
  final String durationLabel;
  final DateTime expiresAt;
  final bool isCurrentPlan;

  const _ActivePlanBanner({
    required this.isDark,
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
        color: const Color(0xFF00C853).withValues(alpha: isDark ? 0.14 : 0.10),
        borderRadius: AppRadius.card,
        border: Border.all(
          color: const Color(0xFF00C853).withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF00E676),
            size: 20,
          ),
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
  final bool isDark;
  final VoidCallback onClose;

  const _Header({
    required this.planName,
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
  final PlanTierStyle tier;
  final bool isDark;
  final bool selected;
  final bool isActive;
  final VoidCallback onTap;

  const _DurationCard({
    required this.duration,
    required this.tier,
    required this.isDark,
    required this.selected,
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
        height: 146,
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: tier.cardGradient,
                )
              : null,
          color: selected ? null : AppColors.card(isDark),
          borderRadius: AppRadius.xl,
          border: Border.all(
            color: selected
                ? const Color(0xFFFFD66B)
                : AppColors.border(isDark).withValues(alpha: 0.75),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: const Color(0xFFFFB300)
                    .withValues(alpha: isDark ? 0.22 : 0.18),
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
            if (isActive)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E676).withValues(alpha: 0.18),
                  borderRadius: AppRadius.circular,
                ),
                child: const Text(
                  'ACTIVE',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistExtraBold,
                    fontSize: 9,
                    letterSpacing: 0.5,
                    color: Color(0xFF00E676),
                  ),
                ),
              )
            else
              const SizedBox(height: 16),
            Text(
              duration.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.sm,
                color: selected ? Colors.white : AppColors.textPrimary(isDark),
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
                            ? const Color(0xFFFFD66B)
                            : AppColors.textSecondary(isDark),
                      ),
                    ),
                    TextSpan(
                      text: '${duration.price}',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistExtraBold,
                        fontSize: 28,
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary(isDark),
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: selected
                  ? const Color(0xFFFFD66B)
                  : AppColors.textHint(isDark),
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
  final PlanTierStyle tier;
  final bool isDark;

  const _FeaturesCard({
    required this.planName,
    required this.features,
    required this.tier,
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
          color: const Color(0xFFFFD66B).withValues(alpha: isDark ? 0.22 : 0.35),
          width: 0.9,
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
              Icon(tier.icon, color: tier.accent, size: 19),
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
                    gradient: LinearGradient(colors: tier.buttonGradient),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _iconForFeature(features[i]),
                    color: Colors.white,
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
                const Icon(
                  Icons.check_rounded,
                  color: Color(0xFF00E676),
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
  final PlanTierStyle tier;
  final bool isLoading;
  final bool isCurrentActiveDuration;
  final String label;
  final VoidCallback? onTap;

  const _BottomCta({
    required this.isDark,
    required this.tier,
    required this.isLoading,
    required this.isCurrentActiveDuration,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !isLoading;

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
                      text: 'By tapping Subscribe, you will be charged, your '
                          'subscription will auto-renew for the same price and '
                          'duration until you cancel, and you agree to our ',
                    ),
                    TextSpan(
                      text: 'Terms',
                      style: TextStyle(
                        color: tier.accent,
                        fontFamily: AppFonts.urbanistSemiBold,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          GestureDetector(
            onTap: enabled ? onTap : null,
            child: Opacity(
              opacity: enabled || isLoading ? 1 : 0.5,
              child: Container(
                width: double.infinity,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: tier.pillGradient,
                  ),
                  borderRadius: AppRadius.circular,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFB300)
                          .withValues(alpha: isDark ? 0.25 : 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: isLoading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: tier.pillTextColor,
                        ),
                      )
                    : Text(
                        label,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.md,
                          color: tier.pillTextColor,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
