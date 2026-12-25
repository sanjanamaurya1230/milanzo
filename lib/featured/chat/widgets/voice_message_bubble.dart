import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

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

  late final List<double> _waveformBars = _generateBars(widget.messageId);

  static List<double> _generateBars(int seed) {
    final rng = math.Random(seed == 0 ? 42 : seed.abs());
    return List<double>.generate(
      28,
      (i) => 0.25 + rng.nextDouble() * 0.75,
    );
  }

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
  void didUpdateWidget(covariant VoiceMessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.durationSeconds != oldWidget.durationSeconds &&
        widget.durationSeconds != null &&
        widget.durationSeconds! > 0 &&
        !_isPlaying &&
        _position == Duration.zero) {
      _duration = Duration(seconds: widget.durationSeconds!);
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
      if (!isRemote) {
        await _player.play(DeviceFileSource(widget.audioUrl));
        return;
      }

      final cachedFile = await _getOrDownloadAudio(widget.audioUrl);
      if (!mounted) return;
      if (cachedFile != null) {
        await _player.play(DeviceFileSource(cachedFile.path));
      } else {
        await _player.play(UrlSource(widget.audioUrl));
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = false;
        });
      }
    }
  }

  Future<File?> _getOrDownloadAudio(String url) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}voice_cache',
      );
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }

      final uri = Uri.tryParse(url);
      final ext = (uri?.pathSegments.isNotEmpty ?? false) &&
              uri!.pathSegments.last.contains('.')
          ? uri.pathSegments.last.split('.').last
          : 'm4a';
      final fileName = 'voice_${url.hashCode.abs()}.$ext';
      final file = File('${cacheDir.path}${Platform.pathSeparator}$fileName');

      if (await file.exists() && await file.length() > 0) {
        return file;
      }

      final client = HttpClient();
      try {
        final request = await client.getUrl(Uri.parse(url));
        final response = await request.close();
        if (response.statusCode == 200) {
          final bytes = await response.fold<List<int>>(
            <int>[],
            (prev, chunk) => prev..addAll(chunk),
          );
          await file.writeAsBytes(bytes, flush: true);
          return file;
        }
      } finally {
        client.close();
      }
    } catch (_) {}
    return null;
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
      width: 220,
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                VoiceWaveformProgress(
                  bars: _waveformBars,
                  progress: progress.clamp(0.0, 1.0),
                  activeColor: accentColor,
                  inactiveColor: accentColor.withValues(alpha: 0.28),
                  onSeek: totalMs > 0
                      ? (val) {
                          final target = Duration(
                            milliseconds: (val * totalMs).round(),
                          );
                          _player.seek(target);
                        }
                      : null,
                ),
                const SizedBox(height: 5),
                Text(
                  _isPlaying || _position > Duration.zero
                      ? '${_formatDuration(_position)} / ${_formatDuration(_duration)}'
                      : _formatDuration(_duration),
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: 10.5,
                    color: widget.metaColor,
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

/// Interactive waveform progress bar used in both chat bubbles and recording preview.
class VoiceWaveformProgress extends StatelessWidget {
  final List<double> bars;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<double>? onSeek;
  final double height;

  const VoiceWaveformProgress({
    super.key,
    required this.bars,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    this.onSeek,
    this.height = 24,
  });

  void _handleTouch(Offset localPos, double width) {
    if (onSeek == null || width <= 0) return;
    onSeek!((localPos.dx / width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _handleTouch(details.localPosition, width),
          onHorizontalDragUpdate: (details) =>
              _handleTouch(details.localPosition, width),
          child: SizedBox(
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(bars.length, (i) {
                final barProgress = (i + 1) / bars.length;
                final isActive = barProgress <= progress && progress > 0;
                return Container(
                  width: 3,
                  height: (bars[i].clamp(0.15, 1.0) * height),
                  decoration: BoxDecoration(
                    color: isActive ? activeColor : inactiveColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }
}
