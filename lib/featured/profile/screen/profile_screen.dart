import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/profile/model/active_subs_model.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:intl/intl.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/screen/edit_profile_screen.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plan_tier_style.dart';
import 'package:date_your_love/featured/profile/screen/plans_screen/plans_detail_screen.dart';
import 'package:date_your_love/featured/profile/screen/setting_screen.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final profileAsync = ref.watch(profileProvider);
    final glowSize = context.screenWidth * 0.65;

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
            child: profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ProfileErrorView(
                isDark: isDark,
                onRetry: () {
                  ref.read(profileProvider.notifier).refresh();
                  ref.read(plansProvider.notifier).refresh();
                },
              ),
              data: (profile) =>
                  _ProfileBody(isDark: isDark, name: profile?.firstName ?? ''),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileErrorView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRetry;
  const _ProfileErrorView({required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.textHint(isDark)),
            const SizedBox(height: 12),
            Text(
              'Couldn\'t load your profile.',
              style: TextStyle(
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final bool isDark;
  final String name;
  const _ProfileBody({required this.isDark, required this.name});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editProfileProvider);
    final profile = ref.watch(profileProvider).value;
    final isHost = profile?.isHost == true;
    final isVerified = profile?.isVerified == true;
    final status = profile?.verificationStatus?.toLowerCase();
    final isPending = status == 'pending';
    final isRejected = status == 'rejected';
    final rejectReason = profile?.verificationRejectReason;
    final avatar = state.photos.firstWhere((p) => p != null, orElse: () => null);
    final percent = state.completionPercent;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => Future.wait([
        ref.read(profileProvider.notifier).refresh(),
        if (!isHost) ref.read(plansProvider.notifier).refresh(),
      ]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          context.screenWidth * 0.04,
          12,
          context.screenWidth * 0.04,
          40,
        ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.goldGradient,
                boxShadow: [
                  AppColors.goldGlow(opacity: 0.28, blur: 14),
                ],
              ),
              child: CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.card(isDark),
                backgroundImage: avatar != null ? NetworkImage(avatar) : null,
                child: avatar == null
                    ? Icon(
                        Icons.person,
                        color: AppColors.textHint(isDark),
                        size: 30,
                      )
                    : null,
              ),
            ),
            AppSpacing.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          name.isNotEmpty ? name : 'Your Profile',
                          style: TextStyle(
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.xxl,
                            color: AppColors.textPrimary(isDark),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        AppSpacing.w6,
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF1D9BF0),
                          size: 20,
                        ),
                      ],
                    ],
                  ),
                  AppSpacing.h8,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: AppRadius.circular,
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.55),
                            ),
                            boxShadow: [
                              AppColors.primaryGlow(opacity: 0.25, blur: 12),
                            ],
                          ),
                          child: const AppText(
                            title: 'Edit profile',
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.sm,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                      if (!isVerified)
                        GestureDetector(
                          onTap: isPending
                              ? null
                              : () => context.push(AppRoutes.blueTickVerify),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface(isDark),
                              borderRadius: AppRadius.circular,
                              border: Border.all(
                                color: (isPending
                                        ? AppColors.warning
                                        : isRejected
                                            ? AppColors.error
                                            : const Color(0xFF1D9BF0))
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isPending
                                      ? Icons.hourglass_top_rounded
                                      : isRejected
                                          ? Icons.error_outline_rounded
                                          : Icons.verified_outlined,
                                  color: isPending
                                      ? AppColors.warning
                                      : isRejected
                                          ? AppColors.error
                                          : const Color(0xFF1D9BF0),
                                  size: 15,
                                ),
                                AppSpacing.w4,
                                AppText(
                                  title: isPending
                                      ? 'Pending'
                                      : isRejected
                                          ? 'Re-verify'
                                          : 'Get Blue Tick',
                                  fontFamily: AppFonts.urbanistBold,
                                  fontSize: AppFontSize.xs,
                                  color: isPending
                                      ? AppColors.warning
                                      : isRejected
                                          ? AppColors.error
                                          : const Color(0xFF1D9BF0),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.card(isDark).withValues(alpha: 0.9),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: isDark ? 0.24 : 0.35),
                ),
              ),
              child: IconButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
                icon: Icon(
                  Icons.settings_outlined,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
          ],
        ),
        if (isRejected && !isVerified) ...[
          AppSpacing.h16,
          _BlueTickRejectedCard(
            isDark: isDark,
            reason: rejectReason,
            onResubmit: () => context.push(AppRoutes.blueTickVerify),
          ),
        ],
        AppSpacing.h24,
        _CompletionBar(isDark: isDark, percent: percent),
        AppSpacing.h8,
        AppText(
          title: 'Complete your profile to be seen by more people!',
          fontFamily: AppFonts.urbanistReg,
          fontSize: AppFontSize.sm,
          color: AppColors.textSecondary(isDark),
        ),
        AppSpacing.h20,
        _ChecklistTile(
          isDark: isDark,
          icon: Icons.camera_alt_outlined,
          title: 'Add at least 3 photos',
          subtitle: 'Get up to 2x more Likes with 6 pics.',
          done: state.photos.where((p) => p != null).length >= 3,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditProfileScreen()),
          ),
        ),
        AppSpacing.h12,
        _ChecklistTile(
          isDark: isDark,
          icon: Icons.edit_outlined,
          title: 'Add "About Me"',
          subtitle: 'Get up to 25% more matches with an intro.',
          done: state.prompt?.isNotEmpty == true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditProfileScreen()),
          ),
        ),
        AppSpacing.h12,
        _ChecklistTile(
          isDark: isDark,
          icon: Icons.format_quote_rounded,
          title: 'Add a prompt',
          subtitle: 'Show off your personality to spark better conversations.',
          done: state.prompt?.isNotEmpty == true,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EditProfileScreen()),
          ),
        ),
        if (!isHost) ...[
          AppSpacing.h24,
          const _PlansCarousel(),
        ],
      ],
      ),
    );
  }
}

class _BlueTickRejectedCard extends StatelessWidget {
  final bool isDark;
  final String? reason;
  final VoidCallback onResubmit;

  const _BlueTickRejectedCard({
    required this.isDark,
    required this.reason,
    required this.onResubmit,
  });

  @override
  Widget build(BuildContext context) {
    final hasReason = reason != null && reason!.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.error.withValues(alpha: isDark ? 0.20 : 0.11),
            AppColors.surface(isDark),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.42),
        ),
        boxShadow: [
          AppColors.softShadow(opacity: isDark ? 0.25 : 0.08, blur: 12),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gpp_bad_rounded,
              color: AppColors.error,
              size: 22,
            ),
          ),
          AppSpacing.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title: 'Blue Tick Rejected',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.error,
                ),
                AppSpacing.h2,
                AppText(
                  title: hasReason
                      ? reason!.trim()
                      : 'Please re-submit with clear Aadhaar photos.',
                  fontFamily: AppFonts.urbanistMed,
                  fontSize: AppFontSize.xs,
                  color: AppColors.textSecondary(isDark),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          AppSpacing.w10,
          GestureDetector(
            onTap: onResubmit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: AppRadius.circular,
              ),
              child: const AppText(
                title: 'Re-submit',
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.xs,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionBar extends StatelessWidget {
  final bool isDark;
  final int percent;
  const _CompletionBar({required this.isDark, required this.percent});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final fillWidth = constraints.maxWidth * (percent / 100).clamp(0.03, 1.0);
      return SizedBox(
        height: 22,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 6,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: AppColors.divider(isDark),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              height: 6,
              width: fillWidth,
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Positioned(
              left: (fillWidth - 20).clamp(0.0, constraints.maxWidth - 40),
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: AppRadius.circular,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.7),
                    width: 0.9,
                  ),
                ),
                child: AppText(
                  title: '$percent%',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.xs,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _ChecklistTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;
  const _ChecklistTile({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: AppPadding.md,
        decoration: BoxDecoration(
          color: AppColors.card(isDark).withValues(alpha: isDark ? 0.92 : 0.94),
          borderRadius: AppRadius.card,
          border: Border.all(
            color: AppColors.gold.withValues(alpha: isDark ? 0.22 : 0.32),
          ),
          boxShadow: [
            AppColors.softShadow(opacity: isDark ? 0.28 : 0.06, blur: 14),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            AppSpacing.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title: title,
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
                  ),
                  AppSpacing.h4,
                  AppText(
                    title: subtitle,
                    fontFamily: AppFonts.urbanistReg,
                    fontSize: AppFontSize.xs,
                    height: 1.3,
                    color: AppColors.textSecondary(isDark),
                  ),
                ],
              ),
            ),
            AppSpacing.w12,
            Container(
              height: 22,
              width: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppColors.primary : Colors.transparent,
                border: done ? null : Border.all(color: AppColors.border(isDark), width: 1.4),
              ),
              child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlansCarousel extends ConsumerStatefulWidget {
  const _PlansCarousel();

  @override
  ConsumerState<_PlansCarousel> createState() => _PlansCarouselState();
}

class _PlansCarouselState extends ConsumerState<_PlansCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.86);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(plansProvider);
    final activeSub = ref.watch(activeSubscriptionProvider).value;
    final hasActivePlan = ref.watch(profileProvider).value?.isActivePlan == true;

    return plansAsync.when(
      loading: () => SizedBox(
        height: context.screenHeight * 0.18,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => SizedBox(
        height: context.screenHeight * 0.06,
        child: Center(
          child: TextButton(
            onPressed: () => ref.read(plansProvider.notifier).refresh(),
            child: const AppText(title: 'Couldn\'t load plans — tap to retry'),
          ),
        ),
      ),
      data: (plans) {
        if (plans.isEmpty) return const SizedBox.shrink();
        if (plans.length == 1) {
          final plan = plans.first;
          final isActive = (activeSub != null && activeSub.planId == plan.planId) ||
              (activeSub == null && hasActivePlan);
          return _PlanBannerCard(
            plan: plan,
            isActive: isActive,
            activeSub: isActive ? activeSub : null,
            fullWidth: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: plan)),
            ),
          );
        }
        return SizedBox(
          height: 212,
          child: PageView.builder(
            controller: _controller,
            padEnds: false,
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final plan = plans[index];
              final isActive = activeSub != null && activeSub.planId == plan.planId;
              return _PlanBannerCard(
                plan: plan,
                isActive: isActive,
                activeSub: isActive ? activeSub : null,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: plan)),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _PlanBannerCard extends ConsumerWidget {
  final Plan plan;
  final bool isActive;
  final ActiveSubscription? activeSub;
  final bool fullWidth;
  final VoidCallback onTap;
  const _PlanBannerCard({
    required this.plan,
    required this.isActive,
    this.activeSub,
    this.fullWidth = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final tier = PlanTierStyle.fromName(plan.planName, isDark: isDark);
    final accent = tier.accent;
    final subtitleText = isActive
        ? (activeSub != null
            ? '${activeSub!.durationLabel} · Valid until ${DateFormat('d MMM yyyy').format(activeSub!.expiresAt)}'
            : '${plan.planName} Plan Active')
        : (plan.description.isNotEmpty
            ? plan.description
            : '${plan.features.length} premium benefits unlocked');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(right: fullWidth ? 0 : 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: tier.cardGradient,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: const Color(0xFFFFD66B)
                .withValues(alpha: isDark ? 0.28 : 0.42),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFB300)
                  .withValues(alpha: isDark ? 0.18 : 0.22),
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
                right: -14,
                bottom: -14,
                child: Transform.rotate(
                  angle: -0.22,
                  child: Icon(
                    tier.icon,
                    size: 136,
                    color: (isDark ? Colors.white : accent)
                        .withValues(alpha: isDark ? 0.06 : 0.08),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: tier.titleGradient,
                          ).createShader(bounds),
                          child: Icon(
                            tier.icon,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        AppSpacing.w10,
                        Expanded(
                          child: ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: tier.titleGradient,
                            ).createShader(bounds),
                            child: AppText(
                              title: plan.planName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: 21,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00E676)
                                  .withValues(alpha: 0.16),
                              borderRadius: AppRadius.circular,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 12,
                                  color: Color(0xFF00E676),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'ACTIVE',
                                  style: TextStyle(
                                    fontFamily: AppFonts.urbanistBold,
                                    fontSize: 10,
                                    letterSpacing: 0.5,
                                    color: Color(0xFF00E676),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: AppRadius.circular,
                            ),
                            child: AppText(
                              title: 'From \u20b9${plan.startingPrice}',
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: 11.5,
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                    AppSpacing.h12,
                    AppText(
                      title: subtitleText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: 14,
                      height: 1.4,
                      color: Colors.white.withValues(alpha: 0.86),
                    ),
                    AppSpacing.h18,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: tier.pillGradient,
                        ),
                        borderRadius: AppRadius.circular,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(
                              alpha: isDark ? 0.28 : 0.22,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isActive ? 'Manage Plan' : 'Subscribe',
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: 14,
                              color: tier.pillTextColor,
                            ),
                          ),
                          if (isActive) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: tier.pillTextColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

