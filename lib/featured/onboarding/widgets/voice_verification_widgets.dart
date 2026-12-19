import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/featured/onboarding/models/voice_challenge_model.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class VoiceLanguageSelector extends StatelessWidget {
  final bool isDark;
  final VoiceLanguage selected;
  final bool disabled;
  final ValueChanged<VoiceLanguage> onChanged;

  const VoiceLanguageSelector({
    super.key,
    required this.isDark,
    required this.selected,
    required this.disabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.circular,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Row(
        children: VoiceLanguage.values.map((lang) {
          final isSelected = lang == selected;
          return Expanded(
            child: GestureDetector(
              onTap: disabled ? null : () => onChanged(lang),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppColors.primaryGradient : null,
                  borderRadius: AppRadius.circular,
                ),
                child: Center(
                  child: AppText(
                    title: lang.label,
                    fontFamily: isSelected
                        ? AppFonts.urbanistBold
                        : AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.sm,
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.textSecondary(isDark),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class VoiceInstructionsCard extends StatelessWidget {
  final bool isDark;

  const VoiceInstructionsCard({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: AppRadius.md,
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.record_voice_over_rounded,
            size: 16,
            color: AppColors.gold,
          ),
          AppSpacing.w8,
          Expanded(
            child: AppText(
              title:
                  'Speak naturally and clearly — read the complete phrase below.',
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.xs,
              color: AppColors.textSecondary(isDark),
            ),
          ),
        ],
      ),
    );
  }
}

class VoicePromptCard extends StatelessWidget {
  final bool isDark;
  final String prompt;
  final bool isRecording;
  final VoidCallback onNextPrompt;

  const VoicePromptCard({
    super.key,
    required this.isDark,
    required this.prompt,
    required this.isRecording,
    required this.onNextPrompt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppPadding.md,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(
          color: AppColors.gold.withValues(alpha: isDark ? 0.28 : 0.42),
        ),
        boxShadow: [
          AppColors.softShadow(opacity: isDark ? 0.26 : 0.06, blur: 16),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppText(
                title: AppStrings.voicePromptLabel,
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.xs,
                color: AppColors.primary,
              ),
              GestureDetector(
                onTap: isRecording ? null : onNextPrompt,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 14,
                      color: AppColors.gold,
                    ),
                    AppSpacing.w4,
                    AppText(
                      title: AppStrings.voiceNewPromptLabel,
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.xs,
                      color: AppColors.gold,
                    ),
                  ],
                ),
              ),
            ],
          ),
          AppSpacing.h10,
          AppText(
            title: '"$prompt"',
            fontFamily: AppFonts.frauncesSemiBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
            height: 1.4,
          ),
        ],
      ),
    );
  }
}

class VoiceTranscriptPreviewCard extends StatelessWidget {
  final bool isDark;
  final String transcript;

  const VoiceTranscriptPreviewCard({
    super.key,
    required this.isDark,
    required this.transcript,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppPadding.md,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            title: 'Listening...',
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.xs,
            color: AppColors.primary,
          ),
          AppSpacing.h6,
          AppText(
            title: '"$transcript"',
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: AppColors.textPrimary(isDark),
          ),
        ],
      ),
    );
  }
}

class VoicePhraseMatchedCard extends StatelessWidget {
  final bool isDark;
  final String matchedText;

  const VoicePhraseMatchedCard({
    super.key,
    required this.isDark,
    required this.matchedText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: AppSizes.iconMd,
          ),
          AppSpacing.w10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  title: 'Phrase matched! Step 2: Record your voice clip',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.xs,
                  color: AppColors.success,
                ),
                AppSpacing.h2,
                AppText(
                  title:
                      'Tap the mic below and read the phrase once to save your audio.',
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.xs,
                  color: AppColors.textPrimary(isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VoicePlaybackCard extends StatelessWidget {
  final bool isDark;
  final bool isPlaying;
  final bool isCompleted;
  final Duration position;
  final Duration duration;
  final String Function(Duration) formatDuration;
  final VoidCallback onTogglePlay;
  final VoidCallback onRetake;

  const VoicePlaybackCard({
    super.key,
    required this.isDark,
    required this.isPlaying,
    required this.isCompleted,
    required this.position,
    required this.duration,
    required this.formatDuration,
    required this.onTogglePlay,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    final totalMs = duration.inMilliseconds;
    final progress = totalMs > 0
        ? (position.inMilliseconds / totalMs).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onTogglePlay,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Icon(
                isPlaying
                    ? Icons.pause_rounded
                    : (isCompleted
                          ? Icons.replay_rounded
                          : Icons.play_arrow_rounded),
                color: AppColors.onPrimary,
                size: 24,
              ),
            ),
          ),
          AppSpacing.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const AppText(
                      title: '(Tap play to listen)',
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.xs,
                      color: AppColors.success,
                    ),
                    AppText(
                      title:
                          '${formatDuration(position)} / ${formatDuration(duration)}',
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.xs,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
                AppSpacing.h8,
                ClipRRect(
                  borderRadius: AppRadius.circular,
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.border(isDark),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.w6,
          TextButton(
            onPressed: onRetake,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const AppText(
              title: AppStrings.voiceRetryLabel,
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.xs,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class VoiceVerifiedCard extends StatelessWidget {
  final bool isDark;
  final String transcript;
  final VoidCallback onRetake;

  const VoiceVerifiedCard({
    super.key,
    required this.isDark,
    required this.transcript,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppPadding.md,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.success.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_rounded,
            color: AppColors.success,
            size: AppSizes.iconLg,
          ),
          AppSpacing.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  title: AppStrings.voiceVerifiedTitle,
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.success,
                ),
                if (transcript.isNotEmpty) ...[
                  AppSpacing.h4,
                  AppText(
                    title: '"$transcript"',
                    fontFamily: AppFonts.urbanistReg,
                    fontSize: AppFontSize.xs,
                    color: AppColors.textSecondary(isDark),
                  ),
                ],
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onRetake,
            icon: const Icon(
              Icons.refresh_rounded,
              size: 16,
              color: AppColors.gold,
            ),
            label: const AppText(
              title: AppStrings.voiceRetryLabel,
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.xs,
              color: AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

class VoiceMicPermissionCard extends StatelessWidget {
  final bool isDark;
  final String message;
  final bool isPermanentlyDenied;
  final bool isLoading;
  final VoidCallback onAction;

  const VoiceMicPermissionCard({
    super.key,
    required this.isDark,
    required this.message,
    required this.isPermanentlyDenied,
    required this.isLoading,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Container(
        width: double.infinity,
        padding: AppPadding.lg,
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.card,
          border: Border.all(
            color: AppColors.gold.withValues(alpha: isDark ? 0.35 : 0.45),
          ),
          boxShadow: [
            AppColors.softShadow(opacity: isDark ? 0.26 : 0.06, blur: 16),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.mic_off_rounded,
              color: AppColors.primary,
              size: AppSizes.iconXl,
            ),
            AppSpacing.h12,
            AppText(
              title: message,
              textAlign: TextAlign.center,
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.md,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h20,
            AppButton(
              label: isPermanentlyDenied
                  ? AppStrings.openSettingsLabel
                  : AppStrings.grantPermissionLabel,
              isLoading: isLoading,
              onPressed: onAction,
            ),
          ],
        ),
      ),
    );
  }
}

class VoiceFailedCard extends StatelessWidget {
  final bool isDark;
  final String? errorMessage;
  final VoidCallback onRetake;

  const VoiceFailedCard({
    super.key,
    required this.isDark,
    required this.errorMessage,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: AppSizes.iconMd,
            ),
          ),
          AppSpacing.w10,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppText(
                  title: AppStrings.voiceFailedTitle,
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.error,
                ),
                AppSpacing.h4,
                AppText(
                  title: errorMessage ?? AppStrings.voiceFailedTooShort,
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.xs,
                  color: AppColors.textPrimary(isDark),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRetake,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const AppText(
              title: AppStrings.voiceRetryLabel,
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.xs,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
