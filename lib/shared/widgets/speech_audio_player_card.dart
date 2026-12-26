import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class SpeechAudioPlayerCard extends StatefulWidget {
  final String audioUrl;
  final String? speechText;
  final String? speechLanguage;
  final bool isDark;

  const SpeechAudioPlayerCard({
    super.key,
    required this.audioUrl,
    this.speechText,
    this.speechLanguage,
    required this.isDark,
  });

  @override
  State<SpeechAudioPlayerCard> createState() => _SpeechAudioPlayerCardState();
}

class _SpeechAudioPlayerCardState extends State<SpeechAudioPlayerCard> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  bool _isPlaying = false;
  bool _isLoading = false;
  bool _hasError = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      setState(() {
        _isPlaying = playing;
        if (playing) {
          _isLoading = false;
          _hasError = false;
        }
      });
      if (state == PlayerState.completed) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      }
    });

    _positionSub = _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });

    _durationSub = _player.onDurationChanged.listen((dur) {
      if (!mounted || dur == Duration.zero) return;
      setState(() => _duration = dur);
    });
  }

  @override
  void didUpdateWidget(covariant SpeechAudioPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioUrl != widget.audioUrl) {
      _player.stop();
      _isPlaying = false;
      _isLoading = false;
      _hasError = false;
      _position = Duration.zero;
      _duration = Duration.zero;
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isLoading) return;

    if (_isPlaying) {
      await _player.pause();
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      if (_position > Duration.zero &&
          _duration > Duration.zero &&
          _position < _duration) {
        await _player.resume();
      } else {
        await _player.play(UrlSource(widget.audioUrl));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isPlaying = false;
        _hasError = true;
      });
    }
  }

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = totalSecs ~/ 60;
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final totalMs = _duration.inMilliseconds;
    final currentMs = _position.inMilliseconds.clamp(
      0,
      totalMs > 0 ? totalMs : 1,
    );
    final progress = totalMs > 0 ? currentMs / totalMs : 0.0;
    final hasSpeechText =
        widget.speechText != null && widget.speechText!.trim().isNotEmpty;
    final hasLanguage =
        widget.speechLanguage != null && widget.speechLanguage!.trim().isNotEmpty;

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
              const Icon(
                Icons.graphic_eq_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              AppSpacing.w8,
              Expanded(
                child: AppText(
                  title: 'Voice Intro',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              if (hasLanguage)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: AppRadius.circular,
                  ),
                  child: AppText(
                    title: widget.speechLanguage!.trim(),
                    fontFamily: AppFonts.urbanistSemiBold,
                    fontSize: AppFontSize.xs,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          if (hasSpeechText) ...[
            AppSpacing.h10,
            AppText(
              title: '"${widget.speechText!.trim()}"',
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.sm,
              color: AppColors.textSecondary(isDark),
              height: 1.4,
            ),
          ],
          AppSpacing.h12,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.bg(isDark),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border(isDark)),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _togglePlay,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                    ),
                  ),
                ),
                AppSpacing.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SliderTheme(
                        data: SliderThemeData(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                          activeTrackColor: AppColors.primary,
                          inactiveTrackColor:
                              AppColors.primary.withValues(alpha: 0.2),
                          thumbColor: AppColors.primary,
                        ),
                        child: Slider(
                          value: progress.clamp(0.0, 1.0),
                          onChanged: totalMs > 0
                              ? (val) {
                                  final target = Duration(
                                    milliseconds: (val * totalMs).round(),
                                  );
                                  _player.seek(target);
                                }
                              : null,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            AppText(
                              title: _hasError
                                  ? 'Unable to play audio'
                                  : _formatDuration(_position),
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: AppFontSize.xs,
                              color: _hasError
                                  ? AppColors.nope
                                  : AppColors.textSecondary(isDark),
                            ),
                            if (_duration > Duration.zero)
                              AppText(
                                title: _formatDuration(_duration),
                                fontFamily: AppFonts.urbanistMed,
                                fontSize: AppFontSize.xs,
                                color: AppColors.textSecondary(isDark),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
