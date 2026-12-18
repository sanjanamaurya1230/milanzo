import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/featured/onboarding/models/voice_challenge_model.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/services/voice_phrase_matcher.dart';
import 'package:date_your_love/featured/onboarding/services/voice_quality_analyzer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceVerificationController extends Notifier<VoiceVerificationState> {
  static const int _minSpeechMs = 800;
  static const int _minAudioMs = 1200;
  static const int _minAudioBytes = 2048;

  final SpeechToText _speech = SpeechToText();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();
  final Stopwatch _stopwatch = Stopwatch();

  Timer? _durationTimer;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _playerPosSub;
  StreamSubscription<Duration>? _playerDurSub;

  bool _isSpeechAvailable = false;
  bool _isRequestingPermission = false;
  List<LocaleName> _locales = const [];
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
      unawaited(_speech.cancel().catchError((_) {}));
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

    // Reset all checks so sentence match, noise, and gender must all pass.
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

    if (state.isListeningSpeech) {
      await _stopListeningAndEvaluate();
      return;
    }
    if (state.isRecordingAudio) {
      await _stopAudioRecording();
      return;
    }

    if (state.isPhraseMatched) {
      await _startAudioRecording();
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    if (state.isBusy || _isRequestingPermission) return;
    state = state.copyWith(isBusy: true);
    try {
      await _stopPlaybackIfActive();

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

      if (!_isSpeechAvailable) {
        _isSpeechAvailable = await _speech.initialize(
          onStatus: _onSpeechStatus,
          onError: _onSpeechError,
        );
        if (_isSpeechAvailable) {
          _locales = await _speech.locales();
        }
      }

      if (_disposed) return;
      if (!_isSpeechAvailable) {
        state = state.copyWith(
          status: VoiceVerificationStatus.failed,
          errorMessage: AppStrings.voiceSpeechUnavailable,
        );
        return;
      }

      if (_speech.isListening) {
        await _speech.cancel();
      }

      _stopwatch
        ..reset()
        ..start();
      _durationTimer?.cancel();
      _durationTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (_disposed) return;
        state = state.copyWith(elapsedMs: _stopwatch.elapsedMilliseconds);
      });

      state = state.copyWith(
        status: VoiceVerificationStatus.listeningSpeech,
        recognizedText: '',
        elapsedMs: 0,
        clearError: true,
      );

      final localeId = _resolveLocaleId(state.language);
      await _speech.listen(
        onResult: _onSpeechResult,
        onSoundLevelChange: _onSoundLevel,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          localeId: localeId,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      _durationTimer?.cancel();
      _stopwatch.stop();
      if (!_disposed) {
        state = state.copyWith(
          status: VoiceVerificationStatus.failed,
          errorMessage: AppStrings.voiceSpeechUnavailable,
        );
      }
    } finally {
      if (!_disposed) {
        state = state.copyWith(isBusy: false);
      }
    }
  }

  String _resolveLocaleId(VoiceLanguage language) {
    if (_locales.isEmpty) return language.localeId;
    final normalizedTarget =
        language.localeId.toLowerCase().replaceAll('-', '_');
    for (final locale in _locales) {
      if (locale.localeId.toLowerCase().replaceAll('-', '_') ==
          normalizedTarget) {
        return locale.localeId;
      }
    }
    for (final locale in _locales) {
      if (locale.localeId
          .toLowerCase()
          .startsWith(language.fallbackLocalePrefix)) {
        return locale.localeId;
      }
    }
    return language.localeId;
  }

  void _onSoundLevel(double level) {
    if (_disposed || !state.isListeningSpeech) return;
    final normalized = ((level + 2) / 12).clamp(0.15, 1.0);
    final updated = List<double>.from(state.waveBars)
      ..removeAt(0)
      ..add(normalized);
    state = state.copyWith(waveBars: updated);
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (_disposed) return;
    final words = result.recognizedWords.trim();
    if (words.isNotEmpty) {
      state = state.copyWith(recognizedText: words);
    }
    if (result.finalResult && state.isListeningSpeech) {
      unawaited(_finishSpeechAndEvaluate());
    }
  }

  void _onSpeechStatus(String status) {
    if (_disposed) return;
    if ((status == 'done' || status == 'notListening') &&
        state.isListeningSpeech) {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        if (!_disposed && state.isListeningSpeech) {
          unawaited(_finishSpeechAndEvaluate());
        }
      });
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    if (_disposed || !state.isListeningSpeech) return;
    if (state.recognizedText.trim().isNotEmpty) {
      unawaited(_finishSpeechAndEvaluate());
      return;
    }
    _durationTimer?.cancel();
    _stopwatch.stop();
    state = state.copyWith(
      status: VoiceVerificationStatus.failed,
      errorMessage:
          'Could not detect clear speech (${error.errorMsg}). Please tap the mic and read the full phrase clearly.',
    );
  }

  Future<void> _stopListeningAndEvaluate() async {
    if (state.isBusy) return;
    state = state.copyWith(isBusy: true);
    try {
      await _speech.stop();
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!_disposed && state.isListeningSpeech) {
        await _finishSpeechAndEvaluate();
      }
    } finally {
      if (!_disposed) {
        state = state.copyWith(isBusy: false);
      }
    }
  }

  Future<void> _finishSpeechAndEvaluate() async {
    _durationTimer?.cancel();
    _stopwatch.stop();
    if (_disposed) return;

    final recordedMs = _stopwatch.elapsedMilliseconds;
    final spoken = state.recognizedText.trim();

    if (spoken.isEmpty) {
      state = state.copyWith(
        status: VoiceVerificationStatus.failed,
        errorMessage: recordedMs < _minSpeechMs
            ? AppStrings.voiceFailedTooShort
            : 'No speech detected. Please speak clearly into the microphone and read the full phrase.',
      );
      return;
    }

    final result = VoicePhraseMatcher.evaluate(
      expected: state.currentPrompt,
      spoken: spoken,
    );

    if (result.isMatch) {
      // Fully release SpeechRecognizer before AudioRecorder opens the mic.
      await _speech.cancel().catchError((_) {});
      if (_disposed) return;
      state = state.copyWith(
        status: VoiceVerificationStatus.phraseMatched,
        matchedSpeechText: spoken,
        elapsedMs: 0,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        status: VoiceVerificationStatus.failed,
        errorMessage:
            '${AppStrings.voiceFailedMismatch}\nWe heard: "$spoken"',
      );
    }
  }

  Future<void> _startAudioRecording() async {
    if (state.isBusy) return;
    state = state.copyWith(isBusy: true);
    try {
      await _stopPlaybackIfActive();
      await _deleteRecordedFile();

      if (await _recorder.isRecording()) {
        await _recorder.cancel().catchError((_) {});
      }

      final tempDir = await getTemporaryDirectory();
      final path =
          '${tempDir.path}/milanzo_speech_${DateTime.now().millisecondsSinceEpoch}.wav';

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          noiseSuppress: false,
          echoCancel: false,
          autoGain: false,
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
    } catch (_) {
      _durationTimer?.cancel();
      _ampSub?.cancel();
      _stopwatch.stop();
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
    } catch (_) {
      await _recorder.cancel().catchError((_) {});
      path = null;
    } finally {
      if (!_disposed) {
        state = state.copyWith(isBusy: false);
      }
    }
    if (_disposed) return;

    final resolvedPath = path ?? state.recordedAudioPath;
    final file = resolvedPath != null ? File(resolvedPath) : null;
    final hasBytes =
        file != null && file.existsSync() && file.lengthSync() > _minAudioBytes;

    final expectedWords =
        VoicePhraseMatcher.normalizeWords(state.currentPrompt).length;
    final minRequiredAudioMs = max(_minAudioMs, expectedWords * 200);
    final minRequiredVoicedMs = max(900, expectedWords * 100);

    if (!hasBytes || recordedMs < minRequiredAudioMs) {
      if (file != null && file.existsSync()) {
        await file.delete().catchError((_) => file);
      }
      if (_disposed) return;
      state = state.copyWith(
        status: VoiceVerificationStatus.failed,
        clearMatchedSpeechText: true,
        clearRecordedAudioPath: true,
        errorMessage: AppStrings.voiceFailedTooShort,
      );
      return;
    }

    final expectedGender = ref.read(onboardingDataProvider).gender;
    final tempDir = await getTemporaryDirectory();
    final denoisedPath =
        '${tempDir.path}/milanzo_speech_clean_${DateTime.now().millisecondsSinceEpoch}.wav';

    final quality = await VoiceQualityAnalyzer.denoiseAndValidateWav(
      file,
      outputPath: denoisedPath,
      expectedGender: expectedGender,
      minVoicedMs: minRequiredVoicedMs,
    );
    if (_disposed) return;

    // Remove the raw un-denoised file in all cases.
    await file.delete().catchError((_) => file);

    if (!quality.isValid || quality.denoisedFile == null) {
      final cleanFile = File(denoisedPath);
      if (cleanFile.existsSync()) {
        await cleanFile.delete().catchError((_) => cleanFile);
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
        clearMatchedSpeechText: true,
        clearRecordedAudioPath: true,
        errorMessage: message,
      );
      return;
    }

    state = state.copyWith(
      status: VoiceVerificationStatus.verified,
      recordedAudioPath: quality.denoisedFile!.path,
      playerState: PlayerState.stopped,
      playbackPosition: Duration.zero,
      playbackDuration: Duration(milliseconds: recordedMs),
      clearError: true,
    );
  }

  Future<void> togglePlayback() async {
    final path = state.recordedAudioPath;
    if (path == null || !File(path).existsSync()) return;

    try {
      if (state.playerState == PlayerState.playing) {
        await _player.pause();
      } else if (state.playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        await _player.play(DeviceFileSource(path));
      }
    } catch (_) {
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
      await Future<void>.delayed(const Duration(milliseconds: 250));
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
