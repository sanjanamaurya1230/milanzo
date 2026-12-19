import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/onboarding/models/voice_challenge_model.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/services/voice_phrase_matcher.dart';
import 'package:date_your_love/featured/onboarding/services/voice_quality_analyzer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class VoiceVerificationController extends Notifier<VoiceVerificationState> {
  static const int _minAudioMs = 1200;
  static const int _minAudioBytes = 2048;

  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();

  Timer? _durationTimer;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _playerPosSub;
  StreamSubscription<Duration>? _playerDurSub;

  bool _isRequestingPermission = false;
  bool _disposed = false;

  @override
  VoiceVerificationState build() {
    _disposed = false;
    _setupPlayerListeners();

    ref.onDispose(() {
      _disposed = true;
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
    });

    final initialIndex = _random.nextInt(VoiceLanguage.english.prompts.length);
    Future.microtask(ensureMicPermission);
    return VoiceVerificationState(promptIndex: initialIndex);
  }

  void _setupPlayerListeners() {
    unawaited(_player.setReleaseMode(ReleaseMode.stop));
    _playerStateSub = _player.onPlayerStateChanged.listen((playerState) {
      if (_disposed) return;
      state = state.copyWith(
        playerState: playerState,
        playbackPosition: (playerState == PlayerState.completed ||
                playerState == PlayerState.stopped)
            ? Duration.zero
            : state.playbackPosition,
      );
    });
    _playerPosSub = _player.onPositionChanged.listen((pos) {
      if (_disposed) return;
      state = state.copyWith(playbackPosition: pos);
    });
    _playerDurSub = _player.onDurationChanged.listen((dur) {
      if (_disposed || dur <= Duration.zero) return;
      state = state.copyWith(playbackDuration: dur);
    });
  }

  Future<void> ensureMicPermission() async {
    if (_disposed || _isRequestingPermission) return;
    _isRequestingPermission = true;
    try {
      state = state.copyWith(isCheckingPermission: true);

      var status = await Permission.microphone.status;
      if (!status.isGranted &&
          !status.isPermanentlyDenied &&
          !status.isRestricted) {
        status = await Permission.microphone.request();
      }

      if (_disposed) return;
      _applyPermissionStatus(status, isChecking: false);
    } finally {
      _isRequestingPermission = false;
    }
  }

  Future<void> recheckPermissionOnResume() async {
    if (_disposed ||
        _isRequestingPermission ||
        state.isCheckingPermission ||
        state.hasMicPermission) {
      return;
    }
    final status = await Permission.microphone.status;
    if (_disposed) return;
    _applyPermissionStatus(status, isChecking: false);
  }

  Future<void> handlePermissionAction() async {
    if (state.isPermissionActionLoading) return;
    state = state.copyWith(isPermissionActionLoading: true);
    try {
      if (state.isPermanentlyDenied) {
        await openAppSettings();
      } else {
        await ensureMicPermission();
      }
    } finally {
      if (!_disposed) {
        state = state.copyWith(isPermissionActionLoading: false);
      }
    }
  }

  void _applyPermissionStatus(
    PermissionStatus status, {
    required bool isChecking,
  }) {
    final granted = status.isGranted;
    final permanentlyDenied =
        status.isPermanentlyDenied || status.isRestricted;

    state = state.copyWith(
      isCheckingPermission: isChecking,
      hasMicPermission: granted,
      isPermanentlyDenied: permanentlyDenied,
      errorMessage: granted
          ? null
          : (permanentlyDenied
              ? AppStrings.voiceMicPermissionPermanentDenied
              : AppStrings.voiceMicPermissionDenied),
      clearError: granted,
    );
  }

  Future<void> _stopPlaybackIfActive() async {
    if (state.playerState == PlayerState.playing ||
        state.playerState == PlayerState.paused) {
      await _player.stop().catchError((_) {});
    }
  }

  Future<void> _deleteRecordedFile() async {
    final path = state.recordedAudioPath;
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(VoiceLanguage language) async {
    if (state.isRecording || state.isBusy || state.language == language) return;
    await _stopPlaybackIfActive();
    await _deleteRecordedFile();
    if (_disposed) return;
    final nextIndex = _random.nextInt(language.prompts.length);
    state = state.copyWith(
      language: language,
      promptIndex: nextIndex,
      status: VoiceVerificationStatus.idle,
      recognizedText: '',
      clearMatchedSpeechText: true,
      clearRecordedAudioPath: true,
      playerState: PlayerState.stopped,
      playbackPosition: Duration.zero,
      playbackDuration: Duration.zero,
      elapsedMs: 0,
      clearError: true,
    );
  }

  Future<void> nextPrompt() async {
    if (state.isRecording || state.isBusy) return;
    await _stopPlaybackIfActive();
    await _deleteRecordedFile();
    if (_disposed) return;
    final count = state.language.prompts.length;
    state = state.copyWith(
      promptIndex: (state.promptIndex + 1) % count,
      status: VoiceVerificationStatus.idle,
      recognizedText: '',
      clearMatchedSpeechText: true,
      clearRecordedAudioPath: true,
      playerState: PlayerState.stopped,
      playbackPosition: Duration.zero,
      playbackDuration: Duration.zero,
      elapsedMs: 0,
      clearError: true,
    );
  }

  Future<void> retake() async {
    if (state.isRecording || state.isBusy) return;
    await _stopPlaybackIfActive();
    await _deleteRecordedFile();
    if (_disposed) return;

    state = state.copyWith(
      status: VoiceVerificationStatus.idle,
      recognizedText: '',
      clearMatchedSpeechText: true,
      clearRecordedAudioPath: true,
      playerState: PlayerState.stopped,
      playbackPosition: Duration.zero,
      playbackDuration: Duration.zero,
      elapsedMs: 0,
      clearError: true,
    );
  }

  Future<void> toggleRecording() async {
    if (state.isBusy) return;

    if (state.isRecordingAudio) {
      await _stopAudioRecording();
    } else {
      await _startAudioRecording();
    }
  }

  Future<void> _startAudioRecording() async {
    if (state.isBusy || _isRequestingPermission) return;
    state = state.copyWith(isBusy: true);
    try {
      await _stopPlaybackIfActive();
      await _deleteRecordedFile();

      var perm = await Permission.microphone.status;
      if (!perm.isGranted &&
          !perm.isPermanentlyDenied &&
          !perm.isRestricted) {
        _isRequestingPermission = true;
        try {
          perm = await Permission.microphone.request();
        } finally {
          _isRequestingPermission = false;
        }
      }
      if (_disposed) return;

      if (!perm.isGranted) {
        _applyPermissionStatus(perm, isChecking: false);
        state = state.copyWith(status: VoiceVerificationStatus.idle);
        return;
      }

      if (await _recorder.isRecording()) {
        await _recorder.cancel().catchError((_) {});
      }

      final tempDir = await getTemporaryDirectory();
      final path =
          '${tempDir.path}/milanzo_speech_${DateTime.now().millisecondsSinceEpoch}.wav';

      AppLogger.info('VoiceVerification starting audio recording at $path');
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          noiseSuppress: true,
          echoCancel: true,
          autoGain: true,
        ),
        path: path,
      );

      if (_disposed) return;

      _ampSub?.cancel();
      _ampSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amp) {
        if (_disposed || !state.isRecordingAudio) return;
        final normalized = ((amp.current + 50) / 45).clamp(0.15, 1.0);
        final updated = List<double>.from(state.waveBars)
          ..removeAt(0)
          ..add(normalized);
        state = state.copyWith(waveBars: updated);
      });

      _stopwatch
        ..reset()
        ..start();
      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (_disposed) return;
        state = state.copyWith(elapsedMs: _stopwatch.elapsedMilliseconds);
      });

      state = state.copyWith(
        status: VoiceVerificationStatus.recordingAudio,
        recordedAudioPath: path,
        playerState: PlayerState.stopped,
        playbackPosition: Duration.zero,
        playbackDuration: Duration.zero,
        elapsedMs: 0,
        clearError: true,
      );
    } catch (e, st) {
      _durationTimer?.cancel();
      _ampSub?.cancel();
      _stopwatch.stop();
      AppLogger.error('VoiceVerification start recording error', e, st);
      if (!_disposed) {
        state = state.copyWith(
          status: VoiceVerificationStatus.failed,
          errorMessage: 'Unable to record audio. Please try again.',
        );
      }
    } finally {
      if (!_disposed) {
        state = state.copyWith(isBusy: false);
      }
    }
  }

  Future<void> _stopAudioRecording() async {
    if (state.isBusy) return;
    state = state.copyWith(isBusy: true);
    _durationTimer?.cancel();
    _ampSub?.cancel();
    _stopwatch.stop();
    final recordedMs = _stopwatch.elapsedMilliseconds;

    String? path;
    try {
      path = await _recorder.stop().timeout(const Duration(seconds: 4));
    } catch (e, st) {
      AppLogger.error('VoiceVerification stop recording error', e, st);
      await _recorder.cancel().catchError((_) {});
      path = null;
    }

    if (_disposed) return;

    final resolvedPath = path ?? state.recordedAudioPath;
    final file = resolvedPath != null ? File(resolvedPath) : null;
    final hasBytes =
        file != null && file.existsSync() && file.lengthSync() > _minAudioBytes;

    final expectedWords =
        VoicePhraseMatcher.normalizeWords(state.currentPrompt).length;
    final minRequiredAudioMs = max(_minAudioMs, expectedWords * 160);

    if (!hasBytes || recordedMs < minRequiredAudioMs) {
      if (file != null && file.existsSync()) {
        await file.delete().catchError((_) => file);
      }
      if (_disposed) return;
      state = state.copyWith(
        status: VoiceVerificationStatus.failed,
        isBusy: false,
        clearMatchedSpeechText: true,
        clearRecordedAudioPath: true,
        errorMessage: AppStrings.voiceFailedTooShort,
      );
      return;
    }

    final expectedGender = ref.read(onboardingDataProvider).gender;
    final quality = await VoiceQualityAnalyzer.denoiseAndValidateWav(
      file,
      outputPath: resolvedPath!,
      expectedGender: expectedGender,
      minVoicedMs: max(700, expectedWords * 80),
    );
    if (_disposed) return;

    AppLogger.info(
      'VoiceVerification quality: valid=${quality.isValid}, issue=${quality.issue}, pitch=${quality.medianPitchHz?.toStringAsFixed(1)}Hz, gender=$expectedGender, snr=${quality.snrDb.toStringAsFixed(1)}dB',
    );

    if (!quality.isValid) {
      if (file.existsSync()) {
        await file.delete().catchError((_) => file);
      }
      if (_disposed) return;
      final message = switch (quality.issue) {
        VoiceQualityIssue.tooNoisy => AppStrings.voiceFailedNoisy,
        VoiceQualityIssue.genderMismatch => AppStrings.voiceFailedGenderMismatch,
        VoiceQualityIssue.tooQuiet ||
        VoiceQualityIssue.none => AppStrings.voiceFailedTooShort,
      };
      state = state.copyWith(
        status: VoiceVerificationStatus.failed,
        isBusy: false,
        clearMatchedSpeechText: true,
        clearRecordedAudioPath: true,
        errorMessage: message,
      );
      return;
    }

    state = state.copyWith(
      status: VoiceVerificationStatus.verified,
      isBusy: false,
      matchedSpeechText: state.currentPrompt,
      recordedAudioPath: resolvedPath,
      playerState: PlayerState.stopped,
      playbackPosition: Duration.zero,
      playbackDuration: Duration(milliseconds: recordedMs),
      clearError: true,
    );
  }

  Future<void> togglePlayback() async {
    final path = state.recordedAudioPath;
    if (path == null || !File(path).existsSync()) {
      AppLogger.warning('VoiceVerification playback skipped: file missing');
      return;
    }

    try {
      if (state.playerState == PlayerState.playing) {
        await _player.pause();
      } else if (state.playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        await _player.stop().catchError((_) {});
        await _player.play(DeviceFileSource(path));
      }
    } catch (e, st) {
      AppLogger.error('VoiceVerification playback error', e, st);
      if (!_disposed) {
        state = state.copyWith(
          playerState: PlayerState.stopped,
          playbackPosition: Duration.zero,
        );
      }
    }
  }

  Future<bool> submitVerification() async {
    final path = state.recordedAudioPath;
    if (!state.canContinue ||
        state.isContinuing ||
        path == null ||
        !File(path).existsSync()) {
      return false;
    }
    state = state.copyWith(isContinuing: true);
    try {
      await _stopPlaybackIfActive();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (_disposed) return false;

      final speechLanguage =
          state.language == VoiceLanguage.hindi ? 'Hindi' : 'English';
      final speechText = state.matchedSpeechText?.trim().isNotEmpty == true
          ? state.matchedSpeechText!.trim()
          : state.currentPrompt;

      ref.read(onboardingDataProvider.notifier).updateVoice(
            voiceFile: File(path),
            voicePrompt: speechText,
            speechLanguage: speechLanguage,
          );
      AppLogger.info('VoiceVerification submitted for $speechLanguage');
      return true;
    } finally {
      if (!_disposed) {
        state = state.copyWith(isContinuing: false);
      }
    }
  }
}

final voiceVerificationProvider =
    NotifierProvider<VoiceVerificationController, VoiceVerificationState>(
  VoiceVerificationController.new,
);
