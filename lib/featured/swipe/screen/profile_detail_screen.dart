import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/like/provider/block_user_provider.dart';
import 'package:date_your_love/featured/swipe/provider/profile_action_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/widgets/photo_slider.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _reportReasons = <String>[
  'Inappropriate photos',
  'Fake profile',
  'Harassment or abusive behavior',
  'Spam or scam',
  'Underage user',
  'Other',
];

String _formatRelationshipGoal(dynamic raw) {
  if (raw == null) return '';
  if (raw is List) return raw.map((e) => e.toString()).join(', ');

  final text = raw.toString().trim();
  if (text.startsWith('[') && text.endsWith(']')) {
    return text.substring(1, text.length - 1).trim();
  }
  return text;
}

class ProfileDetailScreen extends ConsumerStatefulWidget {
  final SwipeProfile profile;
  const ProfileDetailScreen({super.key, required this.profile});

  @override
  ConsumerState<ProfileDetailScreen> createState() =>
      _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends ConsumerState<ProfileDetailScreen> {
  bool _isBusy = false;

  Future<bool> _confirmBlockDialog(bool isDark) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface(isDark),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        title: AppText(
          title: 'Block ${widget.profile.name}?',
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.lg,
          color: AppColors.textPrimary(isDark),
        ),
        content: AppText(
          title:
          "They won't be able to see your profile or message you anymore. You can unblock them later.",
          fontFamily: AppFonts.urbanistReg,
          fontSize: AppFontSize.sm,
          color: AppColors.textSecondary(isDark),
          height: 1.4,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: AppText(
              title: 'Cancel',
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.sm,
              color: AppColors.textSecondary(isDark),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const AppText(
              title: 'Block',
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.sm,
              color: AppColors.nope,
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _handleBlock(bool isDark) async {
    if (_isBusy) return;
    final confirmed = await _confirmBlockDialog(isDark);
    if (!confirmed || !mounted) return;

    setState(() => _isBusy = true);
    final success =
    await ref.read(profileActionsProvider.notifier).block(widget.profile.id);
    if (!mounted) return;

    if (success) {
      ref.read(swipeProvider.notifier).removeProfileFromDeck(widget.profile.id);
      final targetId = int.tryParse(widget.profile.id);
      if (targetId != null) {
        ref.read(chatRoomsProvider.notifier).updateBlockStatus(targetId, true);
      }
      ref.read(blockedUsersProvider.notifier).add(widget.profile.id);
      setState(() => _isBusy = false);
      AppToast.success(context, '${widget.profile.name} has been blocked');
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      setState(() => _isBusy = false);
      AppToast.error(context, error ?? 'Something went wrong. Please try again.');
    }
  }

  Future<void> _handleUnblock() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final success =
    await ref.read(profileActionsProvider.notifier).unblock(widget.profile.id);
    if (!mounted) return;

    if (success) {
      final targetId = int.tryParse(widget.profile.id);
      if (targetId != null) {
        ref.read(chatRoomsProvider.notifier).updateBlockStatus(targetId, false);
      }
      ref.read(blockedUsersProvider.notifier).remove(widget.profile.id);
      setState(() => _isBusy = false);
      AppToast.success(context, '${widget.profile.name} has been unblocked');
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      setState(() => _isBusy = false);
      AppToast.error(context, error ?? 'Something went wrong. Please try again.');
    }
  }


  Future<void> _handleReport(bool isDark, bool alreadyReported) async {
    if (_isBusy || alreadyReported) return;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportSheet(profile: widget.profile, isDark: isDark),
    );

    if (!mounted || submitted != true) return;

    ref.read(swipeProvider.notifier).removeProfileFromDeck(widget.profile.id);
    final targetId = int.tryParse(widget.profile.id);
    if (targetId != null) {
      ref.read(chatRoomsProvider.notifier).updateReportStatus(targetId, true);
    }
    ref.read(reportedUsersProvider.notifier).add(widget.profile.id);
    AppToast.success(context, 'Report submitted. Thanks for keeping the community safe.');
  }

  void _openMoreSheet(
      bool isDark, {
        required bool isBlocked,
        required bool isReported,
      }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSpacing.h12,
            ListTile(
              leading: Icon(
                isBlocked ? Icons.check_circle_outline_rounded : Icons.block_rounded,
                color: isBlocked ? AppColors.primary : AppColors.textPrimary(isDark),
              ),
              title: AppText(
                title: isBlocked
                    ? 'Unblock ${widget.profile.name}'
                    : 'Block ${widget.profile.name}',
                fontFamily: AppFonts.urbanistSemiBold,
                color: isBlocked ? AppColors.primary : AppColors.textPrimary(isDark),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                isBlocked ? _handleUnblock() : _handleBlock(isDark);
              },
            ),
            ListTile(
              enabled: !isReported,
              leading: Icon(
                isReported ? Icons.flag_rounded : Icons.flag_outlined,
                color: isReported ? AppColors.textHint(isDark) : AppColors.nope,
              ),
              title: AppText(
                title: isReported ? 'Reported' : 'Report',
                fontFamily: AppFonts.urbanistSemiBold,
                color: isReported ? AppColors.textHint(isDark) : AppColors.nope,
              ),
              onTap: isReported
                  ? null
                  : () {
                Navigator.pop(sheetContext);
                _handleReport(isDark, isReported);
              },
            ),
            AppSpacing.h8,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final p = widget.profile;

    // 🔑 FIXED — read block/report status from the shared session
    // provider, falling back to whatever the API told us on first load.
    final blockedIds = ref.watch(blockedUsersProvider);
    final reportedIds = ref.watch(reportedUsersProvider);
    final isBlocked = p.isBlocked || blockedIds.contains(p.id);
    final isReported = p.isReported || reportedIds.contains(p.id);

    // 🔑 NEW — Instagram-style: once blocked, show nothing else. No
    // photos, no bio, no report option — just the message + Unblock.
    if (isBlocked) {
      return Scaffold(
        backgroundColor: AppColors.bg(isDark),
        body: SafeArea(
          child: _BlockedProfileView(
            isDark: isDark,
            name: p.name,
            isBusy: _isBusy,
            onUnblock: _handleUnblock,
            onClose: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }

    final photos = p.photos.isNotEmpty
        ? p.photos
        : (p.imageUrl.isNotEmpty ? [p.imageUrl] : <String>[]);
    final hasBasics =
        p.job.isNotEmpty ||
        p.heightLabel.isNotEmpty ||
        p.heightCm != null ||
        p.gender.isNotEmpty ||
        (p.pronouns != null && p.pronouns!.isNotEmpty) ||
        (p.relationshipType != null && p.relationshipType!.isNotEmpty) ||
        (p.religion != null && p.religion!.isNotEmpty) ||
        (p.familyPlan != null && p.familyPlan!.isNotEmpty) ||
        (p.pets != null && p.pets!.isNotEmpty) ||
        p.education.isNotEmpty ||
        p.communicationStyle.isNotEmpty ||
        p.loveStyle.isNotEmpty ||
        p.zodiac.isNotEmpty;
    final hasLifestyle =
        p.smokingHabit.isNotEmpty ||
        p.drinkingHabit.isNotEmpty ||
        (p.lifestyleWorkout != null && p.lifestyleWorkout!.isNotEmpty) ||
        (p.diet != null && p.diet!.isNotEmpty);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 120),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeaderBar(
                    isDark: isDark,
                    profile: p,
                    onCollapse: () => Navigator.of(context).pop(),
                  ),
                  PhotoSlider(
                    profile: p,
                    photos: photos,
                    onMore: () => _openMoreSheet(
                      isDark,
                      isBlocked: isBlocked,
                      isReported: isReported,
                    ),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -26),
                    child: _LookingForCard(
                      isDark: isDark,
                      value: _formatRelationshipGoal(p.relationshipGoal),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.isOnline) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF22C55E)
                                  .withValues(alpha: 0.14),
                              borderRadius: AppRadius.circular,
                              border: Border.all(
                                color: const Color(0xFF22C55E)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: Color(0xFF22C55E),
                                ),
                                AppSpacing.w6,
                                AppText(
                                  title: 'Online Now',
                                  fontFamily: AppFonts.urbanistBold,
                                  fontSize: AppFontSize.xs,
                                  color: Color(0xFF22C55E),
                                ),
                              ],
                            ),
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.bio.isNotEmpty) ...[
                          _AboutMeCard(
                            isDark: isDark,
                            bio: p.bio,
                            onMore: () => _openMoreSheet(
                              isDark,
                              isBlocked: isBlocked,
                              isReported: isReported,
                            ),
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.prompt != null && p.prompt!.isNotEmpty) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Prompt',
                            icon: Icons.format_quote_rounded,
                            rows: [
                              _DetailRowData(
                                label: 'Answer',
                                icon: Icons.chat_bubble_outline_rounded,
                                value: p.prompt!,
                              ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (hasLifestyle) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Lifestyle',
                            icon: Icons.wine_bar_outlined,
                            rows: [
                              if (p.smokingHabit.isNotEmpty)
                                _DetailRowData(
                                  label: 'Smoking',
                                  icon: Icons.smoking_rooms_outlined,
                                  value: p.smokingHabit,
                                ),
                              if (p.drinkingHabit.isNotEmpty)
                                _DetailRowData(
                                  label: 'Drinking',
                                  icon: Icons.local_bar_outlined,
                                  value: p.drinkingHabit,
                                ),
                              if (p.lifestyleWorkout != null &&
                                  p.lifestyleWorkout!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Workout',
                                  icon: Icons.fitness_center_rounded,
                                  value: p.lifestyleWorkout!,
                                ),
                              if (p.diet != null && p.diet!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Diet',
                                  icon: Icons.restaurant_outlined,
                                  value: p.diet!,
                                ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (hasBasics) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Basics',
                            icon: Icons.badge_outlined,
                            rows: [
                              if (p.job.isNotEmpty)
                                _DetailRowData(
                                  label: 'Job',
                                  icon: Icons.work_outline_rounded,
                                  value: p.job,
                                ),
                              if (p.heightLabel.isNotEmpty ||
                                  p.heightCm != null)
                                _DetailRowData(
                                  label: 'Height',
                                  icon: Icons.height_rounded,
                                  value: p.heightLabel.isNotEmpty
                                      ? p.heightLabel
                                      : '${p.heightCm} cm',
                                ),
                              if (p.gender.isNotEmpty)
                                _DetailRowData(
                                  label: 'Gender',
                                  icon: Icons.person_outline_rounded,
                                  value: p.gender,
                                ),
                              if (p.pronouns != null && p.pronouns!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Pronouns',
                                  icon: Icons.record_voice_over_outlined,
                                  value: p.pronouns!,
                                ),
                              if (p.relationshipType != null &&
                                  p.relationshipType!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Relationship Type',
                                  icon: Icons.people_outline_rounded,
                                  value: p.relationshipType!,
                                ),
                              if (p.religion != null && p.religion!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Religion',
                                  icon: Icons.auto_awesome_outlined,
                                  value: p.religion!,
                                ),
                              if (p.familyPlan != null &&
                                  p.familyPlan!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Family Plan',
                                  icon: Icons.home_outlined,
                                  value: p.familyPlan!,
                                ),
                              if (p.pets != null && p.pets!.isNotEmpty)
                                _DetailRowData(
                                  label: 'Pets',
                                  icon: Icons.pets_rounded,
                                  value: p.pets!,
                                ),
                              if (p.education.isNotEmpty)
                                _DetailRowData(
                                  label: 'Education',
                                  icon: Icons.school_outlined,
                                  value: p.education,
                                ),
                              if (p.communicationStyle.isNotEmpty)
                                _DetailRowData(
                                  label: 'Communication Style',
                                  icon: Icons.chat_bubble_outline_rounded,
                                  value: p.communicationStyle,
                                ),
                              if (p.loveStyle.isNotEmpty)
                                _DetailRowData(
                                  label: 'Love Style',
                                  icon: Icons.favorite_border_rounded,
                                  value: p.loveStyle,
                                ),
                              if (p.zodiac.isNotEmpty)
                                _DetailRowData(
                                  label: 'Zodiac',
                                  icon: Icons.dark_mode_outlined,
                                  value: p.zodiac,
                                ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.moreAbout.isNotEmpty) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'More About Me',
                            icon: Icons.auto_stories_outlined,
                            rows: p.moreAbout
                                .map(
                                  (item) => _DetailRowData(
                                    label: 'Note',
                                    icon: Icons.check_circle_outline_rounded,
                                    value: item,
                                  ),
                                )
                                .toList(),
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.openTo.isNotEmpty) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Open To',
                            icon: Icons.explore_outlined,
                            rows: [
                              _DetailRowData(
                                label: 'Looking for',
                                icon: Icons.favorite_outline_rounded,
                                value: p.openTo.join(', '),
                              ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.languages.isNotEmpty) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Languages',
                            icon: Icons.translate_rounded,
                            rows: [
                              _DetailRowData(
                                label: 'Speaks',
                                icon: Icons.language_rounded,
                                value: p.languagesText,
                              ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.interestedIn.isNotEmpty) ...[
                          _SectionCard(
                            isDark: isDark,
                            title: 'Interested In',
                            icon: Icons.wc_rounded,
                            rows: [
                              _DetailRowData(
                                label: 'Preference',
                                icon: Icons.favorite_outline_rounded,
                                value: p.interestedIn.join(', '),
                              ),
                            ],
                          ),
                          AppSpacing.h14,
                        ],
                        if (p.interests.isNotEmpty) ...[
                          _InterestsCard(
                            isDark: isDark,
                            interests: p.interests,
                          ),
                          AppSpacing.h14,
                        ],
                        AppSpacing.h10,
                        _ActionTile(
                          isDark: isDark,
                          label: 'Block ${p.name}',
                          enabled: !_isBusy,
                          onTap: () => _handleBlock(isDark),
                        ),
                        AppSpacing.h10,
                        _ActionTile(
                          isDark: isDark,
                          label: isReported ? 'Reported' : 'Report ${p.name}',
                          textColor: AppColors.nope,
                          enabled: !_isBusy && !isReported,
                          onTap: () => _handleReport(isDark, isReported),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _BottomActionBar(
                isDark: isDark,
                onReject: () => Navigator.of(context).pop(),
                onSuperLike: () {},
                onLike: () => Navigator.of(context).pop(),
              ),
            ),
            if (_isBusy)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.25),
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 🔑 NEW — the "blocked" state view. No photos, no bio, no other
/// options: just the message and an Unblock button, like Instagram.
class _BlockedProfileView extends StatelessWidget {
  final bool isDark;
  final String name;
  final bool isBusy;
  final VoidCallback onUnblock;
  final VoidCallback onClose;
  const _BlockedProfileView({
    required this.isDark,
    required this.name,
    required this.isBusy,
    required this.onUnblock,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.nope.withValues(alpha: isDark ? 0.18 : 0.1),
                  ),
                  child: const Icon(Icons.block_rounded, size: 34, color: AppColors.nope),
                ),
                AppSpacing.h20,
                AppText(
                  title: 'You have blocked this user',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.lg,
                  color: AppColors.textPrimary(isDark),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.h8,
                AppText(
                  title: "${name.isNotEmpty ? name : 'This user'} can't see your profile or message you, and you won't see them either.",
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                AppSpacing.h24,
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isBusy ? null : onUnblock,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
                    ),
                    child: isBusy
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                        : const AppText(
                      title: 'Unblock',
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.sm,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 12,
          top: 4,
          child: GestureDetector(
            onTap: onClose,
            child: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  AppColors.softShadow(opacity: isDark ? 0.4 : 0.15, blur: 12),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.black87,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet that collects a report reason + optional details and
/// submits it itself, showing an inline loading state on the submit button.
/// Pops with `true` on success so the caller can update UI/deck.
class _ReportSheet extends ConsumerStatefulWidget {
  final SwipeProfile profile;
  final bool isDark;
  const _ReportSheet({required this.profile, required this.isDark});

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  String? _selectedReason;
  final _detailsController = TextEditingController();

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) return;
    final success = await ref.read(profileActionsProvider.notifier).report(
      targetUserId: widget.profile.id,
      reason: _selectedReason!,
      details: _detailsController.text,
    );
    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Could not submit report. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.nope,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final actionState = ref.watch(profileActionsProvider);
    final isSubmitting =
        actionState.isLoading && actionState.activeAction == ProfileActionType.report;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                      color: AppColors.divider(isDark),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                AppSpacing.h16,
                AppText(
                  title: 'Report ${widget.profile.name}',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.lg,
                  color: AppColors.textPrimary(isDark),
                ),
                AppSpacing.h4,
                AppText(
                  title: "Tell us what's wrong. Your report is anonymous.",
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
                AppSpacing.h16,
                ...List.generate(_reportReasons.length, (i) {
                  final reason = _reportReasons[i];
                  final isSelected = _selectedReason == reason;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GestureDetector(
                      onTap: isSubmitting
                          ? null
                          : () => setState(() => _selectedReason = reason),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1)
                              : AppColors.bg(isDark),
                          borderRadius: AppRadius.card,
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border(isDark),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 18,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary(isDark),
                            ),
                            AppSpacing.w10,
                            Expanded(
                              child: AppText(
                                title: reason,
                                fontFamily: AppFonts.urbanistSemiBold,
                                fontSize: AppFontSize.sm,
                                color: AppColors.textPrimary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                AppSpacing.h8,
                TextField(
                  controller: _detailsController,
                  enabled: !isSubmitting,
                  maxLines: 3,
                  style: TextStyle(color: AppColors.textPrimary(isDark)),
                  decoration: InputDecoration(
                    hintText: 'Add details (optional)',
                    hintStyle: TextStyle(color: AppColors.textHint(isDark)),
                    filled: true,
                    fillColor: AppColors.bg(isDark),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.card,
                      borderSide: BorderSide(color: AppColors.border(isDark)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppRadius.card,
                      borderSide: BorderSide(color: AppColors.border(isDark)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppRadius.card,
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                AppSpacing.h16,
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_selectedReason == null || isSubmitting) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.nope,
                      disabledBackgroundColor: AppColors.nope.withValues(alpha: 0.4),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                        : const AppText(
                      title: 'Submit report',
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.sm,
                      color: Colors.white,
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

class _HeaderBar extends StatelessWidget {
  final bool isDark;
  final SwipeProfile profile;
  final VoidCallback onCollapse;
  const _HeaderBar({
    required this.isDark,
    required this.profile,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: AppText(
                    title: profile.name,
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: AppFontSize.xxl,
                    color: AppColors.textPrimary(isDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppSpacing.w8,
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: AppText(
                    title: '${profile.age}',
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.xl,
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
                if (profile.isVerified) ...[
                  AppSpacing.w6,
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF1D9BF0),
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: onCollapse,
            child: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  AppColors.softShadow(opacity: isDark ? 0.4 : 0.15, blur: 12),
                ],
              ),
              child: const Icon(
                Icons.arrow_downward_rounded,
                color: Colors.black87,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LookingForCard extends StatelessWidget {
  final bool isDark;
  final String value;
  const _LookingForCard({required this.isDark, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.border(isDark)),
          boxShadow: [
            AppColors.softShadow(opacity: isDark ? 0.4 : 0.1, blur: 16),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.search_rounded,
              size: 18,
              color: AppColors.textSecondary(isDark),
            ),
            AppSpacing.w8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    title: 'Looking for',
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.sm,
                    color: AppColors.textSecondary(isDark),
                  ),
                  AppSpacing.h4,
                  AppText(
                    title: value,
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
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

class _AboutMeCard extends StatelessWidget {
  final bool isDark;
  final String bio;
  final VoidCallback onMore;
  const _AboutMeCard({
    required this.isDark,
    required this.bio,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.format_quote_rounded,
                size: 18,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.w8,
              Expanded(
                child: AppText(
                  title: 'About Me',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              GestureDetector(
                onTap: onMore,
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 20,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ],
          ),
          AppSpacing.h10,
          AppText(
            title: bio,
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: AppColors.textSecondary(isDark),
            height: 1.4,
          ),
        ],
      ),
    );
  }
}

class _DetailRowData {
  final String label;
  final IconData icon;
  final String value;
  const _DetailRowData({
    required this.label,
    required this.icon,
    required this.value,
  });
}

class _SectionCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final IconData icon;
  final List<_DetailRowData> rows;
  const _SectionCard({
    required this.isDark,
    required this.title,
    required this.icon,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary(isDark)),
              AppSpacing.w8,
              AppText(
                title: title,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ],
          ),
          AppSpacing.h14,
          for (int i = 0; i < rows.length; i++) ...[
            _DetailRowTile(isDark: isDark, data: rows[i]),
            if (i != rows.length - 1) ...[
              AppSpacing.h12,
              Divider(height: 1, color: AppColors.divider(isDark)),
              AppSpacing.h12,
            ],
          ],
        ],
      ),
    );
  }
}

class _DetailRowTile extends StatelessWidget {
  final bool isDark;
  final _DetailRowData data;
  const _DetailRowTile({required this.isDark, required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          title: data.label,
          fontFamily: AppFonts.urbanistMed,
          fontSize: AppFontSize.xs,
          color: AppColors.textSecondary(isDark),
        ),
        AppSpacing.h6,
        Row(
          children: [
            Icon(data.icon, size: 17, color: AppColors.textPrimary(isDark)),
            AppSpacing.w8,
            Expanded(
              child: AppText(
                title: data.value,
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InterestsCard extends StatelessWidget {
  final bool isDark;
  final List<String> interests;
  const _InterestsCard({required this.isDark, required this.interests});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.interests_rounded,
                size: 18,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.w8,
              AppText(
                title: 'Interests',
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ],
          ),
          AppSpacing.h14,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final interest in interests)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg(isDark),
                    borderRadius: AppRadius.circular,
                    border: Border.all(color: AppColors.border(isDark)),
                  ),
                  child: AppText(
                    title: interest,
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.sm,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatefulWidget {
  final bool isDark;
  final String label;
  final Color? textColor;
  final bool enabled;
  final VoidCallback onTap;
  const _ActionTile({
    required this.isDark,
    required this.label,
    required this.onTap,
    this.textColor,
    this.enabled = true,
  });

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _scale = 0.97) : null,
      onTapCancel: widget.enabled ? () => setState(() => _scale = 1) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _scale = 1) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.5,
        child: AnimatedScale(
          scale: _scale,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.surface(widget.isDark),
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.border(widget.isDark)),
            ),
            child: AppText(
              title: widget.label,
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.sm,
              color: widget.textColor ?? AppColors.textPrimary(widget.isDark),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  final bool isDark;
  final VoidCallback onReject;
  final VoidCallback onSuperLike;
  final VoidCallback onLike;
  const _BottomActionBar({
    required this.isDark,
    required this.onReject,
    required this.onSuperLike,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.bg(isDark).withValues(alpha: 0.0),
            AppColors.bg(isDark).withValues(alpha: 0.92),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _CircleButton(
            icon: Icons.close_rounded,
            size: 56,
            iconSize: 26,
            bg: AppColors.surface(isDark),
            border: AppColors.border(isDark),
            iconColor: AppColors.textPrimary(isDark),
            onTap: onReject,
          ),
          _CircleButton(
            icon: Icons.star_rounded,
            size: 46,
            iconSize: 20,
            bg: AppColors.surface(isDark),
            border: AppColors.border(isDark),
            iconColor: AppColors.superLike,
            onTap: onSuperLike,
          ),
          _CircleButton(
            icon: Icons.favorite_rounded,
            size: 56,
            iconSize: 26,
            bg: AppColors.primary,
            border: Colors.transparent,
            iconColor: Colors.white,
            onTap: onLike,
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatefulWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final Color bg;
  final Color border;
  final Color iconColor;
  final VoidCallback onTap;
  const _CircleButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.bg,
    required this.border,
    required this.iconColor,
    required this.onTap,
  });

  @override
  State<_CircleButton> createState() => _CircleButtonState();
}

class _CircleButtonState extends State<_CircleButton> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.85),
      onTapCancel: () => setState(() => _scale = 1),
      onTapUp: (_) => setState(() => _scale = 1),
      onTap: widget.onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: _scale),
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutBack,
        builder: (context, value, child) =>
            Transform.scale(scale: value, child: child),
        child: Container(
          height: widget.size,
          width: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.bg,
            border: Border.all(color: widget.border, width: 1.2),
            boxShadow: [AppColors.softShadow(opacity: 0.18, blur: 16)],
          ),
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.iconColor,
          ),
        ),
      ),
    );
  }
}