import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/models/voice_challenge_model.dart';
import 'package:date_your_love/featured/onboarding/provider/voice_verification_provider.dart';
import 'package:date_your_love/featured/onboarding/widgets/voice_verification_widgets.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class VoiceVerificationScreen extends ConsumerStatefulWidget {
  const VoiceVerificationScreen({super.key});

  @override
  ConsumerState<VoiceVerificationScreen> createState() =>
      _VoiceVerificationScreenState();
}

class _VoiceVerificationScreenState
    extends ConsumerState<VoiceVerificationScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref
          .read(voiceVerificationProvider.notifier)
          .recheckPermissionOnResume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds;
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _statusLabel(VoiceVerificationState state) {
    if (state.isListeningSpeech) {
      return 'Step 1/2: Listening for phrase match… (${_formatDuration(Duration(milliseconds: state.elapsedMs))})';
    }
    if (state.isRecordingAudio) {
      return 'Step 2/2: Recording voice clip… (${_formatDuration(Duration(milliseconds: state.elapsedMs))})';
    }
    if (state.status == VoiceVerificationStatus.phraseMatched) {
      return 'Tap microphone to record your voice clip';
    }
    if (state.isVerified) {
      return AppStrings.voiceVerifiedBody;
    }
    return 'Step 1/2: Tap microphone & read the phrase';
  }

  Future<void> _onContinue() async {
    final ok = await ref
        .read(voiceVerificationProvider.notifier)
        .submitVerification();
    if (ok && mounted) {
      context.go(AppRoutes.location);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceVerificationProvider);
    final controller = ref.read(voiceVerificationProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final micSize = (context.screenWidth * 0.18).clamp(64.0, 78.0);

    return OnboardingScaffold(
      step: 9,
      totalSteps: 10,
      title: AppStrings.voiceVerifyTitle,
      subtitle: AppStrings.voiceVerifySubtitle,
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: AppStrings.continueLabel,
        isLoading: state.isContinuing,
        onPressed: state.canContinue ? _onContinue : null,
      ),
      child: state.isCheckingPermission
          ? const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : !state.hasMicPermission
              ? VoiceMicPermissionCard(
                  isDark: isDark,
                  message:
                      state.errorMessage ?? AppStrings.voiceMicPermissionDenied,
                  isPermanentlyDenied: state.isPermanentlyDenied,
                  isLoading: state.isPermissionActionLoading,
                  onAction: controller.handlePermissionAction,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VoiceLanguageSelector(
                      isDark: isDark,
                      selected: state.language,
                      disabled: state.isRecording || state.isBusy,
                      onChanged: controller.setLanguage,
                    ),
                    AppSpacing.h10,
                    VoiceInstructionsCard(isDark: isDark),
                    AppSpacing.h12,
                    VoicePromptCard(
                      isDark: isDark,
                      prompt: state.currentPrompt,
                      isRecording: state.isRecording,
                      onNextPrompt: controller.nextPrompt,
                    ),
                    if (state.status == VoiceVerificationStatus.failed) ...[
                      AppSpacing.h12,
                      VoiceFailedCard(
                        isDark: isDark,
                        errorMessage: state.errorMessage,
                        onRetake: controller.retake,
                      ),
                    ] else if (state.status ==
                        VoiceVerificationStatus.phraseMatched) ...[
                      AppSpacing.h12,
                      VoicePhraseMatchedCard(
                        isDark: isDark,
                        matchedText: state.matchedSpeechText ?? '',
                      ),
                    ] else if (state.isVerified) ...[
                      AppSpacing.h12,
                      VoicePlaybackCard(
                        isDark: isDark,
                        isPlaying: state.isPlaying,
                        isCompleted: state.playerState == PlayerState.completed,
                        position: state.playbackPosition,
                        duration: state.playbackDuration,
                        formatDuration: _formatDuration,
                        onTogglePlay: controller.togglePlayback,
                        onRetake: controller.retake,
                      ),
                    ] else if (state.isListeningSpeech &&
                        state.recognizedText.isNotEmpty) ...[
                      AppSpacing.h12,
                      VoiceTranscriptPreviewCard(
                        isDark: isDark,
                        transcript: state.recognizedText,
                      ),
                    ],
                    AppSpacing.h16,
                    Center(
                      child: GestureDetector(
                        onTap:
                            state.isVerified ? null : controller.toggleRecording,
                        child: AnimatedContainer(
                          duration: AppDurations.fast,
                          width: micSize,
                          height: micSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: state.isVerified
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.success,
                                      AppColors.success,
                                    ],
                                  )
                                : AppColors.primaryGradient,
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.75),
                              width: 1.6,
                            ),
                            boxShadow: [
                              AppColors.primaryGlow(
                                opacity: state.isRecording ? 0.55 : 0.30,
                                blur: state.isRecording ? 28 : 16,
                              ),
                            ],
                          ),
                          child: Icon(
                            state.isVerified
                                ? Icons.check_rounded
                                : (state.isRecording
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded),
                            color: AppColors.onPrimary,
                            size: AppSizes.iconLg,
                          ),
                        ),
                      ),
                    ),
                    AppSpacing.h10,
                    AppText(
                      title: _statusLabel(state),
                      textAlign: TextAlign.center,
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.sm,
                      color: state.isVerified
                          ? AppColors.success
                          : AppColors.textSecondary(isDark),
                    ),
                    AppSpacing.h12,
                    SizedBox(
                      height: 30,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(state.waveBars.length, (index) {
                          final level = state.isRecording
                              ? state.waveBars[index]
                              : 0.18;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 110),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: 4,
                            height: 28 * level,
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.circular,
                              color: state.isVerified
                                  ? AppColors.success
                                  : (state.isRecording
                                      ? AppColors.primary
                                      : AppColors.border(isDark)),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
    );
  }
}
