import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_string.dart';

/// Supported languages for voice verification.
enum VoiceLanguage {
  english(
    label: AppStrings.voiceLangEnglish,
    localeId: 'en_US',
    fallbackLocalePrefix: 'en',
    prompts: AppStrings.voicePrompts,
  ),
  hindi(
    label: AppStrings.voiceLangHindi,
    localeId: 'hi_IN',
    fallbackLocalePrefix: 'hi',
    prompts: AppStrings.voicePromptsHindi,
  );

  final String label;
  final String localeId;
  final String fallbackLocalePrefix;
  final List<String> prompts;

  const VoiceLanguage({
    required this.label,
    required this.localeId,
    required this.fallbackLocalePrefix,
    required this.prompts,
  });
}

/// Lifecycle states of the voice verification flow:
/// 1. [idle] -> [listeningSpeech] -> [phraseMatched] (STT verifies the exact sentence)
/// 2. [phraseMatched] -> [recordingAudio] -> [verified] (AudioRecorder records playable file)
enum VoiceVerificationStatus {
  idle,
  listeningSpeech,
  phraseMatched,
  recordingAudio,
  verified,
  failed,
}

/// Immutable state for [VoiceVerificationController].
class VoiceVerificationState {
  final VoiceLanguage language;
  final int promptIndex;
  final VoiceVerificationStatus status;
  final String recognizedText;
  final String? matchedSpeechText;
  final String? recordedAudioPath;
  final PlayerState playerState;
  final Duration playbackPosition;
  final Duration playbackDuration;
  final String? errorMessage;
  final int elapsedMs;
  final List<double> waveBars;
  final bool isCheckingPermission;
  final bool hasMicPermission;
  final bool isPermanentlyDenied;
  final bool isBusy;
  final bool isContinuing;
  final bool isPermissionActionLoading;

  const VoiceVerificationState({
    this.language = VoiceLanguage.english,
    this.promptIndex = 0,
    this.status = VoiceVerificationStatus.idle,
    this.recognizedText = '',
    this.matchedSpeechText,
    this.recordedAudioPath,
    this.playerState = PlayerState.stopped,
    this.playbackPosition = Duration.zero,
    this.playbackDuration = Duration.zero,
    this.errorMessage,
    this.elapsedMs = 0,
    this.waveBars = const [
      0.18, 0.18, 0.18, 0.18, 0.18, 0.18, 0.18, 0.18,
      0.18, 0.18, 0.18, 0.18, 0.18, 0.18, 0.18, 0.18,
    ],
    this.isCheckingPermission = true,
    this.hasMicPermission = false,
    this.isPermanentlyDenied = false,
    this.isBusy = false,
    this.isContinuing = false,
    this.isPermissionActionLoading = false,
  });

  String get currentPrompt =>
      language.prompts[promptIndex % language.prompts.length];

  bool get isListeningSpeech =>
      status == VoiceVerificationStatus.listeningSpeech;
  bool get isRecordingAudio =>
      status == VoiceVerificationStatus.recordingAudio;
  bool get isRecording => isListeningSpeech || isRecordingAudio;
  bool get isPhraseMatched => matchedSpeechText != null;
  bool get isVerified =>
      status == VoiceVerificationStatus.verified && recordedAudioPath != null;
  bool get isPlaying => playerState == PlayerState.playing;
  bool get canContinue => hasMicPermission && isVerified && !isRecording && !isBusy;

  VoiceVerificationState copyWith({
    VoiceLanguage? language,
    int? promptIndex,
    VoiceVerificationStatus? status,
    String? recognizedText,
    String? matchedSpeechText,
    bool clearMatchedSpeechText = false,
    String? recordedAudioPath,
    bool clearRecordedAudioPath = false,
    PlayerState? playerState,
    Duration? playbackPosition,
    Duration? playbackDuration,
    String? errorMessage,
    bool clearError = false,
    int? elapsedMs,
    List<double>? waveBars,
    bool? isCheckingPermission,
    bool? hasMicPermission,
    bool? isPermanentlyDenied,
    bool? isBusy,
    bool? isContinuing,
    bool? isPermissionActionLoading,
  }) {
    return VoiceVerificationState(
      language: language ?? this.language,
      promptIndex: promptIndex ?? this.promptIndex,
      status: status ?? this.status,
      recognizedText: recognizedText ?? this.recognizedText,
      matchedSpeechText: clearMatchedSpeechText
          ? null
          : (matchedSpeechText ?? this.matchedSpeechText),
      recordedAudioPath: clearRecordedAudioPath
          ? null
          : (recordedAudioPath ?? this.recordedAudioPath),
      playerState: playerState ?? this.playerState,
      playbackPosition: playbackPosition ?? this.playbackPosition,
      playbackDuration: playbackDuration ?? this.playbackDuration,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      elapsedMs: elapsedMs ?? this.elapsedMs,
      waveBars: waveBars ?? this.waveBars,
      isCheckingPermission: isCheckingPermission ?? this.isCheckingPermission,
      hasMicPermission: hasMicPermission ?? this.hasMicPermission,
      isPermanentlyDenied: isPermanentlyDenied ?? this.isPermanentlyDenied,
      isBusy: isBusy ?? this.isBusy,
      isContinuing: isContinuing ?? this.isContinuing,
      isPermissionActionLoading:
          isPermissionActionLoading ?? this.isPermissionActionLoading,
    );
  }
}
