import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

enum _VoiceVerifyStatus { idle, recording, recorded, failed }

class VoiceVerificationScreen extends ConsumerStatefulWidget {
  const VoiceVerificationScreen({super.key});

  @override
  ConsumerState<VoiceVerificationScreen> createState() =>
      _VoiceVerificationScreenState();
}

class _VoiceVerificationScreenState
    extends ConsumerState<VoiceVerificationScreen> with WidgetsBindingObserver {
  static const int _minRecordingMs = 1500;
  static const int _minWavBytes = 4096;

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();

  late int _promptIndex = _random.nextInt(AppStrings.voicePrompts.length);
  _VoiceVerifyStatus _status = _VoiceVerifyStatus.idle;
  String? _errorMessage;

  bool _isCheckingPermission = true;
  bool _hasMicPermission = false;
  bool _isPermanentlyDenied = false;
  bool _isRecorderBusy = false;
  bool _savedForRegistration = false;

  Timer? _durationTimer;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _playerPosSub;
  StreamSubscription<Duration>? _playerDurSub;

  int _elapsedMs = 0;
  final List<double> _waveBars = List<double>.filled(16, 0.18);

  String? _recordedPath;
  PlayerState _playerState = PlayerState.stopped;
  Duration _playbackPosition = Duration.zero;
  Duration _playbackDuration = Duration.zero;

  String get _currentPrompt => AppStrings.voicePrompts[_promptIndex];

  bool get _isPlaying => _playerState == PlayerState.playing;

  bool get _hasValidRecording {
    final path = _recordedPath;
    if (path == null) return false;
    final file = File(path);
    return file.existsSync() && file.lengthSync() > _minWavBytes;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupPlayerListeners();
    _ensureMicPermission();
  }

  void _setupPlayerListeners() {
    _playerStateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _playerState = state;
        if (state == PlayerState.completed || state == PlayerState.stopped) {
          _playbackPosition = Duration.zero;
        }
      });
    });
    _playerPosSub = _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _playbackPosition = pos);
    });
    _playerDurSub = _player.onDurationChanged.listen((dur) {
      if (!mounted || dur <= Duration.zero) return;
      setState(() => _playbackDuration = dur);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_isCheckingPermission &&
        !_hasMicPermission) {
      _recheckPermissionOnResume();
    }
  }

  Future<void> _recheckPermissionOnResume() async {
    final status = await Permission.microphone.status;
    if (!mounted) return;
    final granted = status.isGranted;
    final permanentlyDenied =
        status.isPermanentlyDenied || status.isRestricted;
    setState(() {
      _hasMicPermission = granted;
      _isPermanentlyDenied = permanentlyDenied;
      if (granted) {
        _errorMessage = null;
      } else {
        _errorMessage = permanentlyDenied
            ? AppStrings.voiceMicPermissionPermanentDenied
            : AppStrings.voiceMicPermissionDenied;
      }
    });
  }

  Future<void> _ensureMicPermission() async {
    setState(() => _isCheckingPermission = true);

    var status = await Permission.microphone.status;
    if (!status.isGranted &&
        !status.isPermanentlyDenied &&
        !status.isRestricted) {
      status = await Permission.microphone.request();
    }

    if (!mounted) return;
    final granted = status.isGranted;
    final permanentlyDenied =
        status.isPermanentlyDenied || status.isRestricted;

    setState(() {
      _isCheckingPermission = false;
      _hasMicPermission = granted;
      _isPermanentlyDenied = permanentlyDenied;
      if (granted) {
        _errorMessage = null;
      } else {
        _errorMessage = permanentlyDenied
            ? AppStrings.voiceMicPermissionPermanentDenied
            : AppStrings.voiceMicPermissionDenied;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _durationTimer?.cancel();
    _ampSub?.cancel();
    _playerStateSub?.cancel();
    _playerPosSub?.cancel();
    _playerDurSub?.cancel();
    _stopwatch.stop();
    unawaited(_player.dispose());
    unawaited(
      _recorder
          .cancel()
          .catchError((_) {})
          .whenComplete(() => _recorder.dispose().catchError((_) {})),
    );
    if (!_savedForRegistration) {
      unawaited(_deleteRecordedFile());
    }
    super.dispose();
  }

  Future<void> _deleteRecordedFile() async {
    final path = _recordedPath;
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Best-effort temp file cleanup.
    }
  }

  Future<void> _pickNewPrompt() async {
    if (_status == _VoiceVerifyStatus.recording) return;
    await _stopPlaybackIfActive();
    await _deleteRecordedFile();
    if (!mounted) return;
    setState(() {
      _promptIndex = (_promptIndex + 1) % AppStrings.voicePrompts.length;
      _recordedPath = null;
      _playerState = PlayerState.stopped;
      _playbackPosition = Duration.zero;
      _playbackDuration = Duration.zero;
      _elapsedMs = 0;
      _savedForRegistration = false;
      _status = _VoiceVerifyStatus.idle;
      _errorMessage = null;
    });
  }

  Future<void> _toggleRecording() async {
    if (_isRecorderBusy) return;
    if (_status == _VoiceVerifyStatus.recording) {
      await _stopRecording();
      return;
    }
    await _startRecording();
  }

  Future<void> _stopPlaybackIfActive() async {
    if (_playerState == PlayerState.playing ||
        _playerState == PlayerState.paused) {
      await _player.stop().catchError((_) {});
    }
  }

  Future<void> _togglePlayback() async {
    final path = _recordedPath;
    if (path == null || !File(path).existsSync()) return;

    try {
      if (_playerState == PlayerState.playing) {
        await _player.pause();
      } else if (_playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        await _player.play(DeviceFileSource(path));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _playerState = PlayerState.stopped;
        _playbackPosition = Duration.zero;
      });
    }
  }

  Future<void> _retakeRecording() async {
    if (_isRecorderBusy || _status == _VoiceVerifyStatus.recording) return;
    await _stopPlaybackIfActive();
    await _deleteRecordedFile();
    if (!mounted) return;
    setState(() {
      _recordedPath = null;
      _playerState = PlayerState.stopped;
      _playbackPosition = Duration.zero;
      _playbackDuration = Duration.zero;
      _elapsedMs = 0;
      _savedForRegistration = false;
      _errorMessage = null;
      _status = _VoiceVerifyStatus.idle;
    });
  }

  Future<void> _startRecording() async {
    if (_isRecorderBusy) return;
    _isRecorderBusy = true;
    try {
      await _stopPlaybackIfActive();

      var perm = await Permission.microphone.status;
      if (!perm.isGranted &&
          !perm.isPermanentlyDenied &&
          !perm.isRestricted) {
        perm = await Permission.microphone.request();
      }
      if (!perm.isGranted) {
        if (!mounted) return;
        final permanentlyDenied =
            perm.isPermanentlyDenied || perm.isRestricted;
        setState(() {
          _hasMicPermission = false;
          _isPermanentlyDenied = permanentlyDenied;
          _status = _VoiceVerifyStatus.idle;
          _errorMessage = permanentlyDenied
              ? AppStrings.voiceMicPermissionPermanentDenied
              : AppStrings.voiceMicPermissionDenied;
        });
        return;
      }

      if (await _recorder.isRecording()) {
        await _recorder.cancel().catchError((_) {});
      }

      await _deleteRecordedFile();

      final tempDir = await getTemporaryDirectory();
      final path =
          '${tempDir.path}/milanzo_voice_${DateTime.now().millisecondsSinceEpoch}.wav';

      _elapsedMs = 0;
      _recordedPath = null;
      _savedForRegistration = false;
      _playerState = PlayerState.stopped;
      _playbackPosition = Duration.zero;
      _playbackDuration = Duration.zero;

      await _recorder
          .start(
            const RecordConfig(
              encoder: AudioEncoder.wav,
              sampleRate: 16000,
              numChannels: 1,
            ),
            path: path,
          )
          .timeout(const Duration(seconds: 4));

      if (!mounted) return;

      _ampSub?.cancel();
      _ampSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amp) {
        if (!mounted) return;
        final normalized = ((amp.current + 50) / 45).clamp(0.15, 1.0);
        setState(() {
          _waveBars.removeAt(0);
          _waveBars.add(normalized);
        });
      });

      _stopwatch
        ..reset()
        ..start();
      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (!mounted) return;
        setState(() => _elapsedMs = _stopwatch.elapsedMilliseconds);
      });

      setState(() {
        _status = _VoiceVerifyStatus.recording;
        _errorMessage = null;
      });
    } catch (_) {
      _durationTimer?.cancel();
      _ampSub?.cancel();
      _stopwatch.stop();
      if (!mounted) return;
      setState(() {
        _status = _VoiceVerifyStatus.failed;
        _errorMessage = AppStrings.voiceMicPermissionDenied;
      });
    } finally {
      _isRecorderBusy = false;
    }
  }

  Future<void> _stopRecording() async {
    if (_isRecorderBusy) return;
    _isRecorderBusy = true;
    _durationTimer?.cancel();
    _ampSub?.cancel();
    _stopwatch.stop();
    final recordedMs = _stopwatch.elapsedMilliseconds;

    String? recordedPath;
    try {
      recordedPath = await _recorder.stop().timeout(const Duration(seconds: 4));
    } catch (_) {
      await _recorder.cancel().catchError((_) {});
      recordedPath = null;
    } finally {
      _isRecorderBusy = false;
    }
    if (!mounted) return;

    final file = recordedPath != null ? File(recordedPath) : null;
    final hasAudioBytes =
        file != null && file.existsSync() && file.lengthSync() > _minWavBytes;
    if (!hasAudioBytes || recordedMs < _minRecordingMs) {
      if (file != null && file.existsSync()) {
        await file.delete().catchError((_) => file);
      }
      if (!mounted) return;
      setState(() {
        _recordedPath = null;
        _status = _VoiceVerifyStatus.failed;
        _errorMessage = AppStrings.voiceFailedTooShort;
      });
      return;
    }

    setState(() {
      _recordedPath = recordedPath;
      _playerState = PlayerState.stopped;
      _playbackDuration = Duration(milliseconds: recordedMs);
      _playbackPosition = Duration.zero;
      _status = _VoiceVerifyStatus.recorded;
      _errorMessage = null;
    });
  }

  Future<void> _onContinue() async {
    if (!_hasValidRecording || _status == _VoiceVerifyStatus.recording) return;
    await _stopPlaybackIfActive();

    ref.read(onboardingDataProvider.notifier).updateVoice(
          voiceFile: File(_recordedPath!),
          voicePrompt: _currentPrompt,
        );
    _savedForRegistration = true;

    if (!mounted) return;
    context.go(AppRoutes.location);
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds;
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get _formattedDuration =>
      _formatDuration(Duration(milliseconds: _elapsedMs));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final w = context.screenWidth;
    final micSize = (w * 0.21).clamp(72.0, 88.0);
    final isRecording = _status == _VoiceVerifyStatus.recording;
    final isRecorded = _status == _VoiceVerifyStatus.recorded;
    final canContinue = _hasMicPermission &&
        _hasValidRecording &&
        !isRecording &&
        _status != _VoiceVerifyStatus.failed;

    return OnboardingScaffold(
      step: 8,
      totalSteps: 8,
      title: AppStrings.voiceVerifyTitle,
      subtitle: AppStrings.voiceVerifySubtitle,
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: AppStrings.continueLabel,
        onPressed: canContinue ? _onContinue : null,
      ),
      child: _isCheckingPermission
          ? const Padding(
              padding: EdgeInsets.only(top: 64),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : !_hasMicPermission
              ? _MicPermissionCard(
                  isDark: isDark,
                  message: _errorMessage ?? AppStrings.voiceMicPermissionDenied,
                  isPermanentlyDenied: _isPermanentlyDenied,
                  onAction: _isPermanentlyDenied
                      ? openAppSettings
                      : _ensureMicPermission,
                )
              : Column(
                  children: [
                    AppSpacing.h20,
                    Container(
                      width: double.infinity,
                      padding: AppPadding.md,
                      decoration: BoxDecoration(
                        color: AppColors.card(isDark),
                        borderRadius: AppRadius.card,
                        border: Border.all(
                          color: AppColors.gold
                              .withValues(alpha: isDark ? 0.28 : 0.42),
                        ),
                        boxShadow: [
                          AppColors.softShadow(
                            opacity: isDark ? 0.26 : 0.06,
                            blur: 16,
                          ),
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
                                onTap: isRecording ? null : _pickNewPrompt,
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
                            title: '"$_currentPrompt"',
                            fontFamily: AppFonts.frauncesSemiBold,
                            fontSize: AppFontSize.lg,
                            color: AppColors.textPrimary(isDark),
                            height: 1.35,
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.h24,
                    GestureDetector(
                      onTap: _toggleRecording,
                      child: AnimatedContainer(
                        duration: AppDurations.fast,
                        width: micSize,
                        height: micSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: isRecorded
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
                              opacity: isRecording ? 0.55 : 0.30,
                              blur: isRecording ? 28 : 16,
                            ),
                          ],
                        ),
                        child: Icon(
                          isRecorded
                              ? Icons.check_rounded
                              : (isRecording
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded),
                          color: AppColors.onPrimary,
                          size: AppSizes.iconXl,
                        ),
                      ),
                    ),
                    AppSpacing.h12,
                    AppText(
                      title: isRecording
                          ? '${AppStrings.voiceRecordingNow} ($_formattedDuration)'
                          : (isRecorded
                              ? AppStrings.voiceReadyToSubmit
                              : AppStrings.voiceTapToRecord),
                      textAlign: TextAlign.center,
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.sm,
                      color: isRecorded
                          ? AppColors.success
                          : AppColors.textSecondary(isDark),
                    ),
                    AppSpacing.h16,
                    SizedBox(
                      height: 36,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_waveBars.length, (index) {
                          final level = isRecording ? _waveBars[index] : 0.18;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 110),
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            width: 4,
                            height: 32 * level,
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.circular,
                              color: isRecorded
                                  ? AppColors.success
                                  : (isRecording
                                      ? AppColors.primary
                                      : AppColors.border(isDark)),
                            ),
                          );
                        }),
                      ),
                    ),
                    AppSpacing.h20,
                    if (_hasValidRecording && !isRecording) ...[
                      _PlaybackCard(
                        isDark: isDark,
                        isPlaying: _isPlaying,
                        isCompleted: _playerState == PlayerState.completed,
                        position: _playbackPosition,
                        duration: _playbackDuration,
                        formatDuration: _formatDuration,
                        onTogglePlay: _togglePlayback,
                        onRetake: _retakeRecording,
                      ),
                      AppSpacing.h16,
                    ],
                    if (_status == _VoiceVerifyStatus.failed)
                      _FailedCard(
                        isDark: isDark,
                        errorMessage: _errorMessage,
                        onRetake: _retakeRecording,
                      ),
                  ],
                ),
    );
  }
}

class _PlaybackCard extends StatelessWidget {
  final bool isDark;
  final bool isPlaying;
  final bool isCompleted;
  final Duration position;
  final Duration duration;
  final String Function(Duration) formatDuration;
  final VoidCallback onTogglePlay;
  final VoidCallback onRetake;

  const _PlaybackCard({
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
    final progress =
        totalMs > 0 ? (position.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      padding: AppPadding.md,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onTogglePlay,
            child: Container(
              width: 44,
              height: 44,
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
                size: 26,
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
                    AppText(
                      title: 'Your Voice Recording',
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.sm,
                      color: AppColors.textPrimary(isDark),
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
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.w8,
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

class _MicPermissionCard extends StatelessWidget {
  final bool isDark;
  final String message;
  final bool isPermanentlyDenied;
  final VoidCallback onAction;

  const _MicPermissionCard({
    required this.isDark,
    required this.message,
    required this.isPermanentlyDenied,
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
              onPressed: onAction,
            ),
          ],
        ),
      ),
    );
  }
}

class _FailedCard extends StatelessWidget {
  final bool isDark;
  final String? errorMessage;
  final VoidCallback onRetake;

  const _FailedCard({
    required this.isDark,
    required this.errorMessage,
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
        border: Border.all(color: AppColors.error.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: AppSizes.iconMd,
              ),
              AppSpacing.w8,
              AppText(
                title: AppStrings.voiceFailedTitle,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: AppColors.error,
              ),
            ],
          ),
          AppSpacing.h6,
          AppText(
            title: errorMessage ?? AppStrings.voiceFailedTooShort,
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.xs,
            color: AppColors.textSecondary(isDark),
          ),
          AppSpacing.h12,
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onRetake,
              child: const AppText(
                title: AppStrings.voiceRetryLabel,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.sm,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
