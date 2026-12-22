import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/subscription_provider.dart';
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
    final durations = plan.durations;
    final safeIndex =
        durations.isEmpty ? 0 : _selectedIndex.clamp(0, durations.length - 1);
    final selectedDuration = durations.isNotEmpty ? durations[safeIndex] : null;

    final activeSub = activeSubAsync.value;
    final isThisPlanActive =
        activeSub != null && activeSub.planId == plan.planId;
    final isThisDurationActive =
        isThisPlanActive && activeSub.durationId == selectedDuration?.id;

    final popularIndex = durations.length >= 3
        ? 1
        : (durations.length == 2 ? 1 : 0);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF1F0C15),
                    Color(0xFF14080E),
                    Color(0xFF0B0408),
                  ]
                : const [
                    Color(0xFFFFF8FA),
                    Color(0xFFFFE9F1),
                    Color(0xFFFFD8E6),
                  ],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SoftHeartsBgPainter(isDark: isDark),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _TopBrandBar(
                    isDark: isDark,
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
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
                            AppSpacing.h12,
                          ],
                          _HeroTitleBlock(plan: plan, isDark: isDark),
                          const SizedBox(height: 22),
                          if (durations.isEmpty)
                            Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Text(
                                  'No durations available for this plan right now.',
                                  style: TextStyle(
                                    fontFamily: AppFonts.urbanistMed,
                                    fontSize: AppFontSize.sm,
                                    color: AppColors.textSecondary(isDark),
                                  ),
                                ),
                              ),
                            )
                          else if (durations.length <= 3)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (int i = 0; i < durations.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 10),
                                  Expanded(
                                    child: _DurationPlanCard(
                                      duration: durations[i],
                                      isDark: isDark,
                                      selected: i == safeIndex,
                                      isPopular: i == popularIndex,
                                      isActive: isThisPlanActive &&
                                          activeSub.durationId ==
                                              durations[i].id,
                                      onTap: () => _selectIndex(i),
                                    ),
                                  ),
                                ],
                              ],
                            )
                          else
                            SizedBox(
                              height: 178,
                              child: ListView.separated(
                                clipBehavior: Clip.none,
                                scrollDirection: Axis.horizontal,
                                itemCount: durations.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, i) {
                                  final duration = durations[i];
                                  return SizedBox(
                                    width: 118,
                                    child: _DurationPlanCard(
                                      duration: duration,
                                      isDark: isDark,
                                      selected: i == safeIndex,
                                      isPopular: i == popularIndex,
                                      isActive: isThisPlanActive &&
                                          activeSub.durationId == duration.id,
                                      onTap: () => _selectIndex(i),
                                    ),
                                  );
                                },
                              ),
                            ),
                          AppSpacing.h18,
                          _FeaturesComparisonTable(
                            planName: plan.planName,
                            features: plan.features,
                            isDark: isDark,
                          ),
                          AppSpacing.h14,
                          _TrustBadgesRow(isDark: isDark),
                        ],
                      ),
                    ),
                  ),
                  _UpgradeBottomBar(
                    isDark: isDark,
                    isLoading: subscribeState.isBusy,
                    isCurrentActiveDuration: isThisDurationActive,
                    planName: plan.planName,
                    selectedDuration: selectedDuration,
                    onTap: (selectedDuration == null ||
                            subscribeState.isBusy ||
                            isThisDurationActive)
                        ? null
                        : () => _onContinue(selectedDuration),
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

class _TopBrandBar extends StatelessWidget {
  final bool isDark;
  final VoidCallback onClose;

  const _TopBrandBar({
    required this.isDark,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.90),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                color: isDark ? Colors.white : const Color(0xFF4A1228),
                size: 20,
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/app_logo_emblem.png',
                      height: 26,
                      width: 26,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Milanzo',
                      style: TextStyle(
                        fontFamily: AppFonts.frauncesBold,
                        fontSize: 22,
                        color: isDark ? Colors.white : const Color(0xFF4A1228),
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'DATING ♥ MEET ♥ CONNECT',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: 8.5,
                    letterSpacing: 1.2,
                    color: isDark
                        ? const Color(0xFFFF8BB2)
                        : const Color(0xFF9A2854),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

class _HeroTitleBlock extends StatelessWidget {
  final Plan plan;
  final bool isDark;

  const _HeroTitleBlock({required this.plan, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final desc = plan.description.isNotEmpty
        ? plan.description
        : 'Upgrade to ${plan.planName} and enjoy unlimited dating & connection features.';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFFFB400),
                    size: 24,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Subscription Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistExtraBold,
                        fontSize: 22,
                        color: isDark ? Colors.white : const Color(0xFF3E0B20),
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 2.5,
                    height: 34,
                    margin: const EdgeInsets.only(top: 2, right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      desc,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: 12.5,
                        height: 1.35,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.85)
                            : const Color(0xFF5A1D35),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: isDark ? 0.35 : 0.22),
                Colors.transparent,
              ],
            ),
          ),
          child: Center(
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF4D8D), Color(0xFFC61C5D)],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.85),
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DurationPlanCard extends StatelessWidget {
  final PlanDuration duration;
  final bool isDark;
  final bool selected;
  final bool isPopular;
  final bool isActive;
  final VoidCallback onTap;

  const _DurationPlanCard({
    required this.duration,
    required this.isDark,
    required this.selected,
    required this.isPopular,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final perDay = duration.perDayPrice;
    final perDayText = '\u20b9${perDay.round()}/day';

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          AnimatedContainer(
            duration: AppDurations.fast,
            curve: Curves.easeOut,
            height: selected ? 156 : 144,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
            decoration: BoxDecoration(
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE61E68), Color(0xFFA80D48)],
                    )
                  : null,
              color: selected
                  ? null
                  : (isDark ? const Color(0xFF1F1218) : Colors.white),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? const Color(0xFFFFD54F)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.14)
                        : const Color(0xFFF3B8CC)),
                width: selected ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.34)
                      : Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
                  blurRadius: selected ? 16 : 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 14,
                      color: selected
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFFFF8BB2)
                              : AppColors.primary),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        duration.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 13,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary(isDark),
                        ),
                      ),
                    ),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '\u20b9${duration.price}',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistExtraBold,
                      fontSize: selected ? 30 : 26,
                      color: selected
                          ? const Color(0xFFFFE066)
                          : AppColors.textPrimary(isDark),
                      height: 1.0,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.black.withValues(alpha: 0.18)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : const Color(0xFFFCEEF3)),
                    borderRadius: AppRadius.circular,
                  ),
                  child: Text(
                    perDayText,
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: 10.5,
                      color: selected
                          ? Colors.white.withValues(alpha: 0.92)
                          : AppColors.textSecondary(isDark),
                    ),
                  ),
                ),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: selected
                      ? const Color(0xFFFFD54F)
                      : AppColors.textHint(isDark),
                ),
              ],
            ),
          ),
          if (isActive || isPopular)
            Positioned(
              top: -13,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isActive
                        ? const [Color(0xFF00C853), Color(0xFF16A34A)]
                        : const [Color(0xFFFFE066), Color(0xFFFFB300)],
                  ),
                  borderRadius: AppRadius.circular,
                  boxShadow: [
                    BoxShadow(
                      color: (isActive
                              ? const Color(0xFF00C853)
                              : const Color(0xFFFFB300))
                          .withValues(alpha: 0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isActive
                          ? Icons.check_circle_rounded
                          : Icons.workspace_premium_rounded,
                      size: 11,
                      color: isActive ? Colors.white : const Color(0xFF4A2500),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      isActive ? 'ACTIVE' : 'POPULAR',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistExtraBold,
                        fontSize: 9.5,
                        letterSpacing: 0.5,
                        color:
                            isActive ? Colors.white : const Color(0xFF4A2500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FeaturesComparisonTable extends StatelessWidget {
  final String planName;
  final List<String> features;
  final bool isDark;

  const _FeaturesComparisonTable({
    required this.planName,
    required this.features,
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
    if (lower.contains('filter')) {
      return Icons.tune_rounded;
    }
    if (lower.contains('incognito') || lower.contains('private')) {
      return Icons.visibility_off_rounded;
    }
    if (lower.contains('video') || lower.contains('call')) {
      return Icons.videocam_rounded;
    }
    return Icons.workspace_premium_rounded;
  }

  String _freeValueFor(String feature) {
    final lower = feature.toLowerCase();
    if (lower.contains('filter')) return 'Limited';
    return '✕';
  }

  @override
  Widget build(BuildContext context) {
    final cardBg = isDark ? const Color(0xFF1D1117) : Colors.white;
    final premiumColBg =
        isDark ? const Color(0xFF282012) : const Color(0xFFFFFCEB);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFF3B8CC);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: isDark ? 0.15 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFD81B60), Color(0xFFAD1457)],
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.diamond_rounded,
                            color: Color(0xFFFFD6E7),
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Features',
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: 13.5,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      alignment: Alignment.center,
                      color: isDark
                          ? const Color(0xFF2A1821)
                          : const Color(0xFFFCE4EC),
                      child: Text(
                        'Free',
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 13,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.85)
                              : const Color(0xFF4A1228),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFFE082), Color(0xFFFFCA28)],
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xFF5D3A00),
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              planName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppFonts.urbanistExtraBold,
                                fontSize: 12.5,
                                color: Color(0xFF4A2500),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (int i = 0; i < features.length; i++)
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFF7D7E3),
                      width: 0.7,
                    ),
                  ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFFF4D8D),
                                      Color(0xFFC61C5D),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _iconForFeature(features[i]),
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  features[i],
                                  style: TextStyle(
                                    fontFamily: AppFonts.urbanistSemiBold,
                                    fontSize: 12,
                                    color: AppColors.textPrimary(isDark),
                                    height: 1.25,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: Text(
                            _freeValueFor(features[i]),
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistBold,
                              fontSize:
                                  _freeValueFor(features[i]) == '✕' ? 14 : 11,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.65)
                                  : const Color(0xFF5A1D35),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Container(
                          color: premiumColBg,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF16A34A),
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrustBadgesRow extends StatelessWidget {
  final bool isDark;
  const _TrustBadgesRow({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textColor = isDark
        ? Colors.white.withValues(alpha: 0.80)
        : const Color(0xFF4A1228);

    Widget item(IconData icon, String label) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: 10.5,
                color: textColor,
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: AppRadius.circular,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Flexible(child: item(Icons.verified_user_rounded, 'Safe & Secure')),
          Flexible(child: item(Icons.group_rounded, 'Verified Profiles')),
          Flexible(child: item(Icons.lock_rounded, 'Privacy Protected')),
        ],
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF00C853).withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: const Color(0xFF00C853).withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF16A34A),
            size: 18,
          ),
          AppSpacing.w8,
          Expanded(
            child: Text(
              isCurrentPlan
                  ? 'You\'re on $planName ($durationLabel) — active until $dateStr'
                  : 'You currently have $planName active until $dateStr.',
              style: TextStyle(
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: 11.5,
                color: AppColors.textPrimary(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeBottomBar extends StatelessWidget {
  final bool isDark;
  final bool isLoading;
  final bool isCurrentActiveDuration;
  final String planName;
  final PlanDuration? selectedDuration;
  final VoidCallback? onTap;

  const _UpgradeBottomBar({
    required this.isDark,
    required this.isLoading,
    required this.isCurrentActiveDuration,
    required this.planName,
    required this.selectedDuration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !isLoading;
    final label = isCurrentActiveDuration
        ? 'Currently Active'
        : selectedDuration == null
            ? 'Upgrade to $planName'
            : 'Upgrade to $planName \u2013 \u20b9${selectedDuration!.price}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled || isLoading ? 1 : 0.55,
          child: Container(
            width: double.infinity,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFFE61E68), Color(0xFFAD1457)],
              ),
              borderRadius: AppRadius.circular,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.38),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD54F),
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: const TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      if (!isCurrentActiveDuration) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.double_arrow_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SoftHeartsBgPainter extends CustomPainter {
  final bool isDark;
  const _SoftHeartsBgPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? const Color(0xFFFF4D8D) : const Color(0xFFFF7AA8))
          .withValues(alpha: isDark ? 0.06 : 0.14)
      ..style = PaintingStyle.fill;

    final centers = [
      Offset(size.width * 0.10, size.height * 0.24),
      Offset(size.width * 0.88, size.height * 0.16),
      Offset(size.width * 0.08, size.height * 0.90),
      Offset(size.width * 0.90, size.height * 0.91),
    ];

    for (var i = 0; i < centers.length; i++) {
      final s = i >= 2 ? 22.0 : 16.0;
      canvas.save();
      canvas.translate(centers[i].dx, centers[i].dy);
      canvas.rotate(i.isEven ? -0.2 : 0.2);
      final path = Path()
        ..moveTo(0, s * 0.35)
        ..cubicTo(-s * 0.55, -s * 0.2, -s, s * 0.25, 0, s)
        ..cubicTo(s, s * 0.25, s * 0.55, -s * 0.2, 0, s * 0.35)
        ..close();
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SoftHeartsBgPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
