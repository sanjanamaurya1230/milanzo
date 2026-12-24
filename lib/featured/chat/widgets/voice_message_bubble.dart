import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks which voice message ID is currently playing so only one plays at a time.
final activeVoiceMessageIdProvider = StateProvider<int?>((ref) => null);

class VoiceMessageBubble extends ConsumerStatefulWidget {
  final int messageId;
  final String audioUrl;
  final int? durationSeconds;
  final bool isMine;
  final bool isDark;
  final Color textColor;
  final Color metaColor;

  const VoiceMessageBubble({
    super.key,
    required this.messageId,
    required this.audioUrl,
    this.durationSeconds,
    required this.isMine,
    required this.isDark,
    required this.textColor,
    required this.metaColor,
  });

  @override
  ConsumerState<VoiceMessageBubble> createState() =>
      _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends ConsumerState<VoiceMessageBubble> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  late Duration _duration = Duration(seconds: widget.durationSeconds ?? 0);

  @override
  void initState() {
    super.initState();
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      final playing = state == PlayerState.playing;
      setState(() {
        _isPlaying = playing;
        if (playing) _isLoading = false;
      });
      if (state == PlayerState.completed) {
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
        if (ref.read(activeVoiceMessageIdProvider) == widget.messageId) {
          ref.read(activeVoiceMessageIdProvider.notifier).state = null;
        }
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
  void dispose() {
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
      if (ref.read(activeVoiceMessageIdProvider) == widget.messageId) {
        ref.read(activeVoiceMessageIdProvider.notifier).state = null;
      }
      return;
    }

    setState(() => _isLoading = true);
    ref.read(activeVoiceMessageIdProvider.notifier).state = widget.messageId;

    try {
      final isRemote = widget.audioUrl.startsWith('http');
      final source = isRemote
          ? UrlSource(widget.audioUrl)
          : DeviceFileSource(widget.audioUrl);
      await _player.play(source);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = false;
        });
      }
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
    ref.listen<int?>(activeVoiceMessageIdProvider, (_, next) {
      if (next != widget.messageId && _isPlaying) {
        _player.pause();
      }
    });

    final totalMs = _duration.inMilliseconds;
    final currentMs = _position.inMilliseconds.clamp(
      0,
      totalMs > 0 ? totalMs : 1,
    );
    final progress = totalMs > 0 ? currentMs / totalMs : 0.0;

    final accentColor = widget.isMine
        ? (widget.isDark ? Colors.white : const Color(0xFF8A2B56))
        : AppColors.primary;

    return SizedBox(
      width: 215,
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accentColor.withValues(alpha: widget.isMine ? 0.22 : 0.14),
              ),
              child: _isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accentColor,
                      ),
                    )
                  : Icon(
                      _isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: accentColor,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5.5,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                    activeTrackColor: accentColor,
                    inactiveTrackColor: accentColor.withValues(alpha: 0.28),
                    thumbColor: accentColor,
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
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    _isPlaying || _position > Duration.zero
                        ? '${_formatDuration(_position)} / ${_formatDuration(_duration)}'
                        : _formatDuration(_duration),
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: 10.5,
                      color: widget.metaColor,
                    ),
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
