import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
// import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/call/model/video_call_log_model.dart';
// import 'package:date_your_love/featured/call/provider/call_provider.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:date_your_love/featured/chat/model/chat_theme.dart';
import 'package:date_your_love/featured/chat/provider/chat_msg_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/chat/provider/current_chat_room_provider.dart';
import 'package:date_your_love/featured/chat/provider/presence_provider.dart';
import 'package:date_your_love/featured/chat/widgets/chat_theme_picker_sheet.dart';
import 'package:date_your_love/featured/chat/widgets/voice_message_bubble.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/swipe/provider/profile_action_provider.dart';
import 'package:date_your_love/featured/swipe/screen/profile_detail_screen.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class ChatRoomRouteArgs {
  final String roomId;
  final ChatRoomUser otherUser;
  final bool canReply;
  const ChatRoomRouteArgs({
    required this.roomId,
    required this.otherUser,
    this.canReply = true,
  });
}

class _TimelineEntry {
  final ChatMessage? message;
  final VideoCallLog? call;

  const _TimelineEntry.message(this.message) : call = null;
  const _TimelineEntry.call(this.call) : message = null;

  DateTime get time =>
      message?.createdAt ??
      call?.sortTime ??
      DateTime.fromMillisecondsSinceEpoch(0);
}

List<_TimelineEntry> _buildTimeline(ChatMessagesState state) {
  final entries = <_TimelineEntry>[
    ...state.messages.map((m) => _TimelineEntry.message(m)),
    ...state.videoCalls.map((c) => _TimelineEntry.call(c)),
  ];
  entries.sort((a, b) => a.time.compareTo(b.time));
  return entries;
}

class ChatRoomScreen extends ConsumerStatefulWidget {
  final ChatRoomRouteArgs args;
  const ChatRoomScreen({super.key, required this.args});

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  static const int _maxVoiceSeconds = 60;

  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _previewPlayer = AudioPlayer();

  StreamSubscription<Map<String, dynamic>>? _typingSub;
  StreamSubscription<Amplitude>? _amplitudeSub;
  StreamSubscription<PlayerState>? _previewStateSub;
  StreamSubscription<Duration>? _previewPosSub;
  Timer? _typingClearTimer;
  Timer? _typingEmitCooldown;
  Timer? _recordTimer;
  final Stopwatch _recordStopwatch = Stopwatch();
  bool _otherIsTyping = false;
  bool _isUploadingImage = false;
  bool _isRecording = false;
  bool _isHoldActive = false;
  bool _isLockedRecording = false;
  bool _isRecordingPaused = false;
  bool _isCancellingRecording = false;
  double _holdDragY = 0.0;
  int _recordSeconds = 0;
  List<double> _liveAmplitudes = List<double>.filled(28, 0.18);

  String? _previewPath;
  int _previewDuration = 0;
  List<double> _previewBars = const [];
  bool _isPreviewPlaying = false;
  Duration _previewPosition = Duration.zero;
  late final NotificationService _notifService;

  late final ChatRoomKey _key = (
    roomId: widget.args.roomId,
    otherUserId: widget.args.otherUser.id,
  );

  @override
  void initState() {
    super.initState();
    _notifService = ref.read(notificationServiceProvider);
    _scrollController.addListener(_onScroll);
    _previewStateSub = _previewPlayer.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() {
        _isPreviewPlaying = s == PlayerState.playing;
        if (s == PlayerState.completed) {
          _isPreviewPlaying = false;
          _previewPosition = Duration.zero;
        }
      });
    });
    _previewPosSub = _previewPlayer.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _previewPosition = pos);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(currentOpenChatRoomIdProvider.notifier).state =
          widget.args.roomId;
      _notifService.activeRoomId = widget.args.roomId;
      _notifService.clearRoomNotifications(
        widget.args.roomId,
        senderName: widget.args.otherUser.firstName,
      );
      _listenTyping();
    });
  }

  void _listenTyping() {
    final socketService = ref.read(socketServiceProvider);
    _typingSub = socketService.typing
        .where((e) => e['roomId']?.toString() == widget.args.roomId)
        .listen((event) {
          if (!mounted) return;
          final isTyping = event['isTyping'] as bool? ?? false;
          _typingClearTimer?.cancel();
          if (isTyping) {
            setState(() => _otherIsTyping = true);
            _typingClearTimer = Timer(const Duration(seconds: 3), () {
              if (mounted) setState(() => _otherIsTyping = false);
            });
          } else {
            setState(() => _otherIsTyping = false);
          }
        });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 80) {
      ref.read(chatMessagesProvider(_key).notifier).loadMore();
    }
  }

  void _onTextChanged(String value) {
    final socketService = ref.read(socketServiceProvider);
    if (value.trim().isEmpty) {
      _typingEmitCooldown?.cancel();
      _typingEmitCooldown = null;
      socketService.emitTyping(
        roomId: widget.args.roomId,
        receiverId: widget.args.otherUser.id,
        isTyping: false,
      );
      return;
    }
    if (_typingEmitCooldown != null) return;
    socketService.emitTyping(
      roomId: widget.args.roomId,
      receiverId: widget.args.otherUser.id,
      isTyping: true,
    );
    _typingEmitCooldown = Timer(const Duration(seconds: 2), () {
      _typingEmitCooldown = null;
    });
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    FocusManager.instance.primaryFocus?.unfocus();

    _typingEmitCooldown?.cancel();
    _typingEmitCooldown = null;
    ref
        .read(socketServiceProvider)
        .emitTyping(
          roomId: widget.args.roomId,
          receiverId: widget.args.otherUser.id,
          isTyping: false,
        );

    final result = await ref
        .read(chatMessagesProvider(_key).notifier)
        .sendMessage(text: text);
    if (!mounted) return;
    if (result == ChatSendResult.needsSubscription) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
    }
    _scrollToBottom();
  }

  Future<void> _sendEmoji(String emoji) async {
    final result = await ref
        .read(chatMessagesProvider(_key).notifier)
        .sendMessage(text: emoji);
    if (!mounted) return;
    if (result == ChatSendResult.needsSubscription) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
    }
    _scrollToBottom();
  }

  void _openEmojiPicker() {
    final isDark = ref.read(isDarkModeProvider);
    const emojis = [
      '❤️', '😍', '😘', '🥰', '😊', '😂',
      '🔥', '✨', '💕', '🌹', '😉', '🤗',
      '👋', '🎉', '🥺', '💖', '🫶', '😋',
      '🤩', '🥳', '💯', '🙈', '💘', '💫',
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(sheetCtx).padding.bottom + 16,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(
            top: BorderSide(
              color: AppColors.gold.withValues(alpha: isDark ? 0.25 : 0.35),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.border(isDark),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: emojis.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 6,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (_, index) {
                final emoji = emojis[index];
                return InkWell(
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _sendEmoji(emoji);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.card(isDark),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked == null) return;
    if (!mounted) return;

    final isDark = ref.read(isDarkModeProvider);
    final caption = await Navigator.of(context).push<String?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _ImagePreviewScreen(
          imageFile: File(picked.path),
          initialCaption: _textController.text.trim(),
          isDark: isDark,
        ),
      ),
    );

    if (caption == null) return;
    await _sendPickedImage(File(picked.path), caption);
  }

  Future<void> _sendPickedImage(File file, String caption) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isUploadingImage = true);
    _textController.clear();
    try {
      final repo = ref.read(chatRepositoryProvider);
      final url = await repo.uploadImage(file);
      if (url.isEmpty) throw Exception('Upload failed');

      final result = await ref
          .read(chatMessagesProvider(_key).notifier)
          .sendMessage(
            text: caption.isNotEmpty ? caption : null,
            imageUrl: url,
          );

      if (!mounted) return;
      if (result == ChatSendResult.needsSubscription) {
        showSubscriptionPromptSheet(context, isSuperlike: false);
      }
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        AppToast.error(context, 'Couldn\'t send image. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<bool> _confirmBlockDialog(bool isDark, String name) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface(isDark),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
        title: AppText(
          title: 'Block $name?',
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

  Future<void> _handleBlockFromChat(bool isDark, String name) async {
    final confirmed = await _confirmBlockDialog(isDark, name);
    if (!confirmed || !mounted) return;

    final otherUser = widget.args.otherUser;
    final success = await ref
        .read(profileActionsProvider.notifier)
        .block(otherUser.id.toString());
    if (!mounted) return;

    if (success) {
      ref
          .read(chatRoomsProvider.notifier)
          .updateBlockStatus(otherUser.id, true);
      ref.invalidate(likesProvider);
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      AppToast.error(
        context,
        error ?? 'Could not block user. Please try again.',
      );
    }
  }

  Future<void> _handleUnblockFromChat() async {
    final otherUser = widget.args.otherUser;
    final success = await ref
        .read(profileActionsProvider.notifier)
        .unblock(otherUser.id.toString());
    if (!mounted) return;

    if (success) {
      ref
          .read(chatRoomsProvider.notifier)
          .updateBlockStatus(otherUser.id, false);
      ref.invalidate(likesProvider);
    } else {
      final error = ref.read(profileActionsProvider).errorMessage;
      AppToast.error(
        context,
        error ?? 'Could not unblock user. Please try again.',
      );
    }
  }

  Future<void> _handleReportFromChat(bool isDark, String name) async {
    final otherUser = widget.args.otherUser;

    ref.read(chatRoomsProvider.notifier).updateReportStatus(otherUser.id, true);
    AppToast.success(
      context,
      'Report submitted. Thanks for keeping the community safe.',
    );
  }

  Future<void> _onHoldStart() async {
    if (_isRecording || _previewPath != null) return;
    _isHoldActive = true;
    _isLockedRecording = false;
    _isRecordingPaused = false;
    _isCancellingRecording = false;
    _holdDragY = 0.0;
    HapticFeedback.mediumImpact();
    await _startRecording(requireHold: true);
  }

  void _onHoldMove(Offset offset) {
    if (!_isHoldActive || _isLockedRecording) return;
    if (offset.dy < -55) {
      _lockRecording();
      return;
    }
    final shouldCancel = offset.dx < -70;
    final clampedY = offset.dy.clamp(-55.0, 0.0);
    if (shouldCancel != _isCancellingRecording ||
        (clampedY - _holdDragY).abs() > 2) {
      if (shouldCancel && !_isCancellingRecording) {
        HapticFeedback.lightImpact();
      }
      if (mounted) {
        setState(() {
          _isCancellingRecording = shouldCancel;
          _holdDragY = clampedY;
        });
      }
    }
  }

  void _lockRecording() {
    if (!_isRecording || _isLockedRecording) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isLockedRecording = true;
      _isHoldActive = false;
      _isCancellingRecording = false;
      _holdDragY = 0.0;
    });
  }

  void _startRecordTimer() {
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      final next = _recordStopwatch.elapsed.inSeconds;
      if (next != _recordSeconds) {
        setState(() => _recordSeconds = next);
      }
      if (next >= _maxVoiceSeconds) {
        AppToast.show(
          context,
          'Maximum 1 minute limit reached. Sending voice message.',
        );
        _stopAndSendRecording();
      }
    });
  }

  Future<void> _togglePauseResume() async {
    if (!_isRecording) return;
    try {
      if (_isRecordingPaused) {
        if (_recordStopwatch.elapsed.inSeconds >= _maxVoiceSeconds) {
          AppToast.show(
            context,
            'Maximum 1 minute limit reached. Sending voice message.',
          );
          await _stopAndSendRecording();
          return;
        }
        await _recorder.resume();
        _recordStopwatch.start();
        _startRecordTimer();
        if (mounted) setState(() => _isRecordingPaused = false);
      } else {
        await _recorder.pause();
        _recordStopwatch.stop();
        _recordTimer?.cancel();
        _recordTimer = null;
        if (mounted) setState(() => _isRecordingPaused = true);
      }
    } catch (_) {}
  }

  Future<void> _onHoldEnd() async {
    if (_isLockedRecording) {
      _isHoldActive = false;
      return;
    }
    final wasCancelling = _isCancellingRecording;
    _isHoldActive = false;
    if (mounted && (_isCancellingRecording || _holdDragY != 0.0)) {
      setState(() {
        _isCancellingRecording = false;
        _holdDragY = 0.0;
      });
    }
    if (!_isRecording) return;
    if (wasCancelling) {
      await _cancelRecording();
    } else {
      await _stopAndSendRecording();
    }
  }

  Future<void> _onMicTap() async {
    if (_isRecording || _previewPath != null) return;
    _isHoldActive = false;
    _isCancellingRecording = false;
    HapticFeedback.selectionClick();
    await _startRecording(requireHold: false);
  }

  Future<void> _startRecording({required bool requireHold}) async {
    if (_isRecording) return;
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        _isHoldActive = false;
        if (!mounted) return;
        AppToast.error(
          context,
          'Microphone permission is required to record voice',
        );
        return;
      }
      if (requireHold && !_isHoldActive) return;

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}${Platform.pathSeparator}voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      AppLogger.debug('[VoiceRecord] Starting AAC-LC 16kHz mono 16kbps at $path');
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 16000,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );

      if (requireHold && !_isHoldActive) {
        await _recorder.cancel();
        return;
      }

      _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((amp) {
            if (!mounted || _isRecordingPaused) return;
            final norm = ((amp.current + 50) / 50).clamp(0.15, 1.0);
            setState(() {
              _liveAmplitudes = [..._liveAmplitudes.skip(1), norm];
            });
          });

      _recordTimer?.cancel();
      _recordStopwatch
        ..reset()
        ..start();
      setState(() {
        _isRecording = true;
        _isRecordingPaused = false;
        _recordSeconds = 0;
        _liveAmplitudes = List<double>.filled(28, 0.18);
      });
      _startRecordTimer();
    } catch (_) {
      _isHoldActive = false;
      if (mounted) {
        setState(() => _isRecording = false);
      }
    }
  }

  Future<void> _cancelRecording() async {
    _isHoldActive = false;
    _recordStopwatch
      ..stop()
      ..reset();
    _recordTimer?.cancel();
    _recordTimer = null;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;
    try {
      await _recorder.cancel();
      AppLogger.debug('[VoiceRecord] Cancelled and cleaned up recording');
    } catch (e) {
      AppLogger.debug('[VoiceRecord] Cancel error (ignored): $e');
    }
    if (mounted) {
      setState(() {
        _isRecording = false;
        _isHoldActive = false;
        _isLockedRecording = false;
        _isRecordingPaused = false;
        _isCancellingRecording = false;
        _holdDragY = 0.0;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopToPreview() async {
    if (!_isRecording) return;
    _recordStopwatch.stop();
    final elapsedMs = _recordStopwatch.elapsedMilliseconds;
    _recordStopwatch.reset();
    _isHoldActive = false;
    _recordTimer?.cancel();
    _recordTimer = null;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;

    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}

    if (path == null) {
      if (mounted) setState(() => _isRecording = false);
      return;
    }

    final duration = (elapsedMs / 1000).round().clamp(1, _maxVoiceSeconds);

    if (mounted) {
      setState(() {
        _isRecording = false;
        _isCancellingRecording = false;
        _recordSeconds = 0;
        _previewPath = path;
        _previewDuration = duration;
        _previewBars = List<double>.from(_liveAmplitudes);
        _previewPosition = Duration.zero;
        _isPreviewPlaying = false;
      });
    }
  }

  Future<void> _togglePreviewPlay() async {
    final path = _previewPath;
    if (path == null) return;
    if (_isPreviewPlaying) {
      await _previewPlayer.pause();
    } else {
      await _previewPlayer.play(DeviceFileSource(path));
    }
  }

  Future<void> _discardPreview() async {
    await _previewPlayer.stop();
    final path = _previewPath;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete().catchError((_) => file);
    }
    if (mounted) {
      setState(() {
        _previewPath = null;
        _previewDuration = 0;
        _previewBars = const [];
        _previewPosition = Duration.zero;
        _isPreviewPlaying = false;
      });
    }
  }

  Future<void> _sendPreview() async {
    final path = _previewPath;
    final duration = _previewDuration;
    if (path == null) return;
    await _previewPlayer.stop();
    if (mounted) {
      setState(() {
        _previewPath = null;
        _previewDuration = 0;
        _previewBars = const [];
        _previewPosition = Duration.zero;
        _isPreviewPlaying = false;
      });
    }
    await _uploadAndSendVoice(File(path), duration);
  }

  Future<void> _stopAndSendRecording() async {
    if (!_isRecording) return;
    _recordStopwatch.stop();
    final elapsedMs = _recordStopwatch.elapsedMilliseconds;
    _recordStopwatch.reset();
    _recordTimer?.cancel();
    _recordTimer = null;
    _amplitudeSub?.cancel();
    _amplitudeSub = null;

    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isRecording = false;
        _isHoldActive = false;
        _isLockedRecording = false;
        _isRecordingPaused = false;
        _isCancellingRecording = false;
        _holdDragY = 0.0;
        _recordSeconds = 0;
      });
    }

    if (path == null || elapsedMs < 800) {
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete().catchError((_) => file);
      }
      if (mounted && elapsedMs < 800) {
        AppToast.show(context, 'Hold longer to record a voice message');
      }
      return;
    }

    final duration = (elapsedMs / 1000).round().clamp(1, _maxVoiceSeconds);
    AppLogger.debug(
      '[VoiceRecord] Stopping & sending: elapsed=${elapsedMs}ms -> duration=${duration}s',
    );
    await _uploadAndSendVoice(File(path), duration);
  }

  Future<void> _uploadAndSendVoice(File file, int duration) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!await file.exists()) return;
    final result = await ref
        .read(chatMessagesProvider(_key).notifier)
        .sendVoiceMessage(file: file, durationSeconds: duration);
    if (!mounted) return;
    if (result == ChatSendResult.needsSubscription) {
      showSubscriptionPromptSheet(context, isSuperlike: false);
    }
    _scrollToBottom();
  }

  @override
  void dispose() {
    if (_notifService.activeRoomId == widget.args.roomId) {
      _notifService.activeRoomId = null;
    }
    _typingSub?.cancel();
    _typingClearTimer?.cancel();
    _typingEmitCooldown?.cancel();
    _recordTimer?.cancel();
    _amplitudeSub?.cancel();
    _previewStateSub?.cancel();
    _previewPosSub?.cancel();
    _recorder.dispose();
    _previewPlayer.dispose();
    _scrollController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final messagesAsync = ref.watch(chatMessagesProvider(_key));
    final myId = int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
    final otherUser = widget.args.otherUser;
    final avatarUrl = otherUser.avatarUrl;
    final otherUserName = otherUser.firstName.isNotEmpty
        ? otherUser.firstName
        : 'Match';

    final selectedThemeId = ref.watch(chatThemeProvider);
    final chatTheme = ChatThemes.byId(selectedThemeId);

    final presenceMap = ref.watch(presenceProvider);
    final isOnline = presenceMap[otherUser.id] ?? false;

    final roomsAsync = ref.watch(chatRoomsProvider);
    final liveRoom =
        roomsAsync.value?.firstWhere(
          (r) => r.roomId == widget.args.roomId,
          orElse: () => ChatRoom(
            roomId: widget.args.roomId,
            otherUser: otherUser,
            canReply: widget.args.canReply,
          ),
        ) ??
        ChatRoom(
          roomId: widget.args.roomId,
          otherUser: otherUser,
          canReply: widget.args.canReply,
        );

    final isBlocked = liveRoom.isBlocked;
    final isBlockedByOther = liveRoom.isBlockedByOther && !isBlocked;

    final myProfileAsync = ref.watch(profileProvider);
    final apiHasActivePlan = myProfileAsync.value?.isActivePlan;
    final hasActivePlan = apiHasActivePlan ?? liveRoom.hasActivePlan;
    final freeRemaining = myProfileAsync.value?.freeMessagesRemaining ?? 0;
    final canSendFreeOrPlan = hasActivePlan || freeRemaining > 0;
    final needsPlan = !liveRoom.canReply || !canSendFreeOrPlan;

    final actionState = ref.watch(profileActionsProvider);
    final isBlockActionBusy =
        actionState.isLoading &&
        (actionState.activeAction == ProfileActionType.block ||
            actionState.activeAction == ProfileActionType.unblock);

    // ref.listen<CallUiState>(callProvider, (previous, next) {
    //   final wasActive = previous?.isActive ?? false;
    //   final justEnded = wasActive && !next.isActive;
    //   if (justEnded && previous?.otherUserId == otherUser.id) {
    //     final notifier = ref.read(chatMessagesProvider(_key).notifier);
    //     notifier.refreshVideoCalls();
    //     Future.delayed(const Duration(milliseconds: 1200), () {
    //       if (mounted) notifier.refreshVideoCalls();
    //     });
    //   }
    // });
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.surface(isDark),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColors.gold.withValues(alpha: isDark ? 0.20 : 0.28),
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary(isDark),
          ),
          onPressed: () {
            ref.read(currentOpenChatRoomIdProvider.notifier).state = null;
            Navigator.of(context).maybePop();
          },
        ),
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            final profile = otherUser.toSwipeProfile(
              isOnline: isOnline && !isBlocked && !isBlockedByOther,
              isBlocked: isBlocked,
              isReported: liveRoom.isReported,
            );
            Navigator.of(context).push(
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 380),
                reverseTransitionDuration: const Duration(milliseconds: 320),
                pageBuilder: (context, animation, secondaryAnimation) =>
                    ProfileDetailScreen(profile: profile),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                      final curved = CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutQuint,
                      );
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 1),
                          end: Offset.zero,
                        ).animate(curved),
                        child: child,
                      );
                    },
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(1.8),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.goldGradient,
                  ),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.card(isDark),
                    backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: (avatarUrl == null || avatarUrl.isEmpty)
                        ? Icon(
                            Icons.person,
                            color: AppColors.textHint(isDark),
                            size: 18,
                          )
                        : null,
                  ),
                ),

                if (isOnline && !isBlocked && !isBlockedByOther)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 10,
                      width: 10,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.shade400,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface(isDark),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            AppSpacing.w10,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppText(
                    title: otherUserName,
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.md,
                    color: AppColors.textPrimary(isDark),
                  ),

                  // AppText(
                  //   title: isBlocked
                  //       ? 'Blocked'
                  //       : (isBlockedByOther
                  //       ? ''
                  //       : (_otherIsTyping ? 'typing…' : (isOnline ? 'Online' : ''))),
                  AppText(
                    title: isBlocked
                        ? 'Blocked'
                        : (isBlockedByOther
                              ? 'Blocked you'
                              : (_otherIsTyping
                                    ? 'typing…'
                                    : (isOnline ? 'Online' : 'Offline'))),
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.xs,
                    color: isBlocked || isBlockedByOther
                        ? AppColors.textHint(isDark)
                        : (_otherIsTyping
                              ? AppColors.primary
                              : (isOnline
                                    ? Colors.greenAccent.shade700
                                    : AppColors.textHint(isDark))),
                  ),
                ],
              ),
            ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.palette_outlined,
              color: AppColors.textPrimary(isDark),
            ),
            onPressed: () => showModalBottomSheet(
              context: context,
              backgroundColor: AppColors.surface(isDark),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (_) => ChatThemePickerSheet(isDark: isDark),
            ),
          ),
          // IconButton(
          //   icon: Icon(
          //     Icons.videocam_rounded,
          //     color: (isBlocked || isBlockedByOther)
          //         ? AppColors.textHint(isDark)
          //         : AppColors.textPrimary(isDark),
          //   ),
          //   onPressed: (isBlocked || isBlockedByOther)
          //       ? null
          //       : () async {
          //     final result = await ref.read(callProvider.notifier).startCall(
          //       calleeId: widget.args.otherUser.id,
          //       calleeName: otherUserName,
          //       calleeAvatar: widget.args.otherUser.avatarUrl,
          //     );
          //     if (!context.mounted) return;
          //     if (result == StartCallResult.ringing) {
          //       context.push(AppRoutes.videoCall);
          //     } else if (result == StartCallResult.busy) {
          //       ScaffoldMessenger.of(context).showSnackBar(
          //         const SnackBar(content: Text('User is busy on another call')),
          //       );
          //     } else {
          //       ScaffoldMessenger.of(context).showSnackBar(
          //         const SnackBar(content: Text('Could not start the call. Please try again.')),
          //       );
          //     }
          //   },
          // ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: AppColors.textPrimary(isDark),
            ),
            color: AppColors.surface(isDark),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
            onSelected: (value) {
              if (value == 'block') _handleBlockFromChat(isDark, otherUserName);
              if (value == 'unblock') _handleUnblockFromChat();
              if (value == 'report')
                _handleReportFromChat(isDark, otherUserName);
            },
            itemBuilder: (context) => [
              if (isBlocked)
                PopupMenuItem(
                  value: 'unblock',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      AppSpacing.w8,
                      AppText(
                        title: 'Unblock $otherUserName',
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: AppFontSize.sm,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                )
              else
                PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(
                        Icons.block_rounded,
                        size: 18,
                        color: AppColors.textPrimary(isDark),
                      ),
                      AppSpacing.w8,
                      AppText(
                        title: 'Block $otherUserName',
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: AppFontSize.sm,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: chatTheme.backgroundDecoration(isDark),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LoveThemePatternPainter(isDark: isDark),
                ),
              ),
            ),
            SafeArea(
              child: Column(
            children: [
              Expanded(
                child: messagesAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 44,
                            color: AppColors.textHint(isDark),
                          ),
                          AppSpacing.h12,
                          AppText(
                            title: 'Couldn\'t load messages',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.md,
                            color: AppColors.textPrimary(isDark),
                          ),
                          AppSpacing.h12,
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(chatMessagesProvider(_key)),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (state) {
                    final timeline = _buildTimeline(state);
                    if (timeline.isEmpty) {
                      return Center(
                        child: AppText(
                          title: 'Say hi to $otherUserName 👋',
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textSecondary(isDark),
                        ),
                      );
                    }
                    final reversed = timeline.reversed.toList();
                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      itemCount:
                          reversed.length + (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (state.isLoadingMore && index == reversed.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  AppSpacing.w8,
                                  AppText(
                                    title: 'Loading previous messages…',
                                    fontFamily: AppFonts.urbanistMed,
                                    fontSize: AppFontSize.xs,
                                    color: AppColors.textHint(isDark),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final entry = reversed[index];
                        if (entry.call != null) {
                          return _CallLogBubble(
                            call: entry.call!,
                            isDark: isDark,
                            myId: myId,
                            otherUserName: otherUserName,
                          );
                        }
                        final msg = entry.message!;
                        return _MessageBubble(
                          message: msg,
                          isMine: msg.senderId == myId,
                          isDark: isDark,
                        );
                      },
                    );
                  },
                ),
              ),
              // 🔑 order matters: "I blocked them" > "they blocked me" >
              // "needs plan" > normal input. Only one bar shows at a time.
              if (isBlocked)
                _BlockedBar(
                  isDark: isDark,
                  name: otherUserName,
                  isBusy: isBlockActionBusy,
                  onUnblock: _handleUnblockFromChat,
                )
              else if (isBlockedByOther)
                _BlockedByOtherBar(name: otherUserName)
              else if (needsPlan)
                _NeedsPlanBar(
                  isDark: isDark,
                  onViewPlans: () =>
                      showSubscriptionPromptSheet(context, isSuperlike: false),
                )
              else ...[
                if (!hasActivePlan && freeRemaining > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    color: AppColors.primary
                        .withValues(alpha: isDark ? 0.14 : 0.08),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        AppSpacing.w6,
                        Expanded(
                          child: AppText(
                            title:
                                '$freeRemaining free message${freeRemaining == 1 ? '' : 's'} remaining',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.xs,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => showSubscriptionPromptSheet(
                            context,
                            isSuperlike: false,
                          ),
                          child: const AppText(
                            title: 'Upgrade',
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.xs,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_isLockedRecording)
                  _LockedRecordingSheet(
                    isDark: isDark,
                    recordSeconds: _recordSeconds,
                    isPaused: _isRecordingPaused,
                    amplitudes: _liveAmplitudes,
                    onDelete: _cancelRecording,
                    onTogglePause: _togglePauseResume,
                    onStopToPreview: _stopToPreview,
                    onSend: _stopAndSendRecording,
                  )
                else
                  _InputBar(
                    controller: _textController,
                    isDark: isDark,
                    isUploadingImage: _isUploadingImage,
                    isRecording: _isRecording,
                    isHoldRecording: _isHoldActive,
                    isCancelling: _isCancellingRecording,
                    holdDragY: _holdDragY,
                    recordSeconds: _recordSeconds,
                    liveAmplitudes: _liveAmplitudes,
                    hasPreview: _previewPath != null,
                    isPreviewPlaying: _isPreviewPlaying,
                    previewDuration: _previewDuration,
                    previewPosition: _previewPosition,
                    previewBars: _previewBars,
                    onChanged: _onTextChanged,
                    onSend: _send,
                    onPickImage: _pickImage,
                    onPickEmoji: _openEmojiPicker,
                    onMicTap: _onMicTap,
                    onHoldStart: _onHoldStart,
                    onHoldMove: _onHoldMove,
                    onHoldEnd: _onHoldEnd,
                    onStopToPreview: _stopToPreview,
                    onSendRecording: _stopAndSendRecording,
                    onCancelRecording: _cancelRecording,
                    onTogglePreviewPlay: _togglePreviewPlay,
                    onSeekPreview: (val) {
                      if (_previewDuration <= 0) return;
                      _previewPlayer.seek(
                        Duration(
                          milliseconds: (val * _previewDuration * 1000).round(),
                        ),
                      );
                    },
                    onDiscardPreview: _discardPreview,
                    onSendPreview: _sendPreview,
                    surfaceColor: chatTheme.surfaceColor(isDark),
                  ),
              ],
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }
}

class _BlockedByOtherBar extends StatelessWidget {
  final String name;
  const _BlockedByOtherBar({required this.name});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final isDark = ref.watch(isDarkModeProvider);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.card(isDark),
            border: Border(top: BorderSide(color: AppColors.border(isDark))),
          ),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.w8,
              Expanded(
                child: AppText(
                  title:
                      "$name blocked you. You can't send messages in this conversation.",
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlockedBar extends StatelessWidget {
  final bool isDark;
  final String name;
  final bool isBusy;
  final VoidCallback onUnblock;

  const _BlockedBar({
    required this.isDark,
    required this.name,
    required this.isBusy,
    required this.onUnblock,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        border: Border(top: BorderSide(color: AppColors.border(isDark))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.block_rounded,
                size: 18,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.w8,
              Expanded(
                child: AppText(
                  title: 'You blocked $name. Unblock to send messages.',
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ],
          ),
          AppSpacing.h10,
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isBusy ? null : onUnblock,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.primary.withValues(
                  alpha: 0.5,
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.circular),
                elevation: 0,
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
    );
  }
}

// 🔑 NEW — shown instead of the input bar when the account has no active
// plan. Tapping opens the same subscription/plan-select sheet used
// elsewhere in the app (swipe limit reached, superlike blocked, etc).
class _NeedsPlanBar extends StatelessWidget {
  final bool isDark;
  final VoidCallback onViewPlans;

  const _NeedsPlanBar({required this.isDark, required this.onViewPlans});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        border: Border(top: BorderSide(color: AppColors.border(isDark))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              AppSpacing.w8,
              Expanded(
                child: AppText(
                  title: 'Get a subscription to keep chatting.',
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
            ],
          ),
          AppSpacing.h10,
          SizedBox(
            width: double.infinity,
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: AppRadius.circular,
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.6),
                ),
              ),
              child: ElevatedButton(
                onPressed: onViewPlans,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.transparent,
                  shadowColor: AppColors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.circular,
                  ),
                  elevation: 0,
                ),
                child: const AppText(
                  title: 'View Plans',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallLogBubble extends StatelessWidget {
  final VideoCallLog call;
  final bool isDark;
  final int myId;
  final String? otherUserName;

  const _CallLogBubble({
    required this.call,
    required this.isDark,
    required this.myId,
    this.otherUserName,
  });

  @override
  Widget build(BuildContext context) {
    final missed = call.isMissedType;
    final icon = missed ? Icons.call_missed_rounded : Icons.videocam_rounded;
    final label = call.timelineLabel(myId, otherUserName);

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: missed ? AppColors.error : AppColors.textSecondary(isDark),
            ),
            AppSpacing.w6,
            AppText(
              title: label,
              fontFamily: AppFonts.urbanistMed,
              fontSize: AppFontSize.xs,
              color: AppColors.textSecondary(isDark),
            ),
            if (call.sortTime != null) ...[
              AppSpacing.w6,
              AppText(
                title: _formatTime(call.sortTime),
                fontSize: AppFontSize.xs,
                color: AppColors.textHint(isDark),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final m = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMine;
  final bool isDark;

  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final sentGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFF8A2B56), Color(0xFF631E3E)]
          : const [Color(0xFFFFB8D0), Color(0xFFFFD6E5)],
    );
    final textColor = isMine
        ? (isDark ? Colors.white : const Color(0xFF360D1E))
        : AppColors.textPrimary(isDark);
    final metaColor = isMine
        ? (isDark ? Colors.white70 : const Color(0xFF7A3852))
        : AppColors.textHint(isDark);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: message.failed
              ? AppColors.error.withValues(alpha: 0.15)
              : (isMine ? null : AppColors.card(isDark)),
          gradient: (!message.failed && isMine) ? sentGradient : null,
          border: (!message.failed && isMine)
              ? Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0xFFF6A8C3).withValues(alpha: 0.55),
                  width: 0.8,
                )
              : null,
          boxShadow: [
            if (!message.failed && isMine)
              BoxShadow(
                color: (isDark ? Colors.black : const Color(0xFFF28BAE))
                    .withValues(alpha: isDark ? 0.28 : 0.18),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMine ? 16 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.imageUrl != null && message.imageUrl!.isNotEmpty)
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) =>
                          _FullScreenImageViewer(imageUrl: message.imageUrl!),
                    ),
                  );
                },
                child: Hero(
                  tag: 'chat_image_${message.id}',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      message.imageUrl!,
                      width: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => Container(
                        height: 120,
                        width: 200,
                        color: AppColors.shimmerBase(isDark),
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ),
            if (message.audioUrl != null && message.audioUrl!.isNotEmpty)
              VoiceMessageBubble(
                key: ValueKey('voice_${message.id}'),
                messageId: message.id,
                audioUrl: message.audioUrl!,
                durationSeconds: message.audioDuration,
                isMine: isMine,
                isDark: isDark,
                textColor: textColor,
                metaColor: metaColor,
              ),
            if (message.message != null && message.message!.isNotEmpty) ...[
              if ((message.imageUrl != null && message.imageUrl!.isNotEmpty) ||
                  (message.audioUrl != null && message.audioUrl!.isNotEmpty))
                const SizedBox(height: 6),
              Text(
                message.message!,
                style: TextStyle(
                  fontFamily: AppFonts.urbanistMed,
                  fontSize: AppFontSize.sm,
                  color: textColor,
                  height: 1.3,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.failed)
                  const Text(
                    'Failed to send',
                    style: TextStyle(fontSize: 10, color: AppColors.error),
                  )
                else if (message.isSending)
                  Text(
                    'Sending…',
                    style: TextStyle(
                      fontSize: 10,
                      color: metaColor,
                    ),
                  )
                else ...[
                  Text(
                    _formatTime(message.createdAt),
                    style: TextStyle(
                      fontSize: 10,
                      color: metaColor,
                    ),
                  ),
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      message.isSeen || message.isDelivered
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 13,
                      color: message.isSeen
                          ? (isDark
                              ? Colors.lightBlueAccent
                              : const Color(0xFF0284C7))
                          : metaColor,
                    ),
                  ],
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final local = dt.toLocal();
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final m = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }
}

// WhatsApp-style full-screen image viewer.
class _FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  const _FullScreenImageViewer({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 64,
            ),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(color: Colors.white54),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LockedRecordingSheet extends StatelessWidget {
  final bool isDark;
  final int recordSeconds;
  final bool isPaused;
  final List<double> amplitudes;
  final VoidCallback onDelete;
  final VoidCallback onTogglePause;
  final VoidCallback onStopToPreview;
  final VoidCallback onSend;

  const _LockedRecordingSheet({
    required this.isDark,
    required this.recordSeconds,
    required this.isPaused,
    required this.amplitudes,
    required this.onDelete,
    required this.onTogglePause,
    required this.onStopToPreview,
    required this.onSend,
  });

  String _formatDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final sheetBg = AppColors.surface(isDark);
    final pauseBg = AppColors.card(isDark);
    final deleteBg = AppColors.error.withValues(alpha: isDark ? 0.16 : 0.10);
    final waveColor = isPaused
        ? AppColors.textHint(isDark)
        : AppColors.primary.withValues(alpha: 0.85);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(
            color: AppColors.gold.withValues(alpha: isDark ? 0.28 : 0.35),
          ),
        ),
        boxShadow: [
          AppColors.softShadow(opacity: isDark ? 0.42 : 0.14, blur: 20),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.border(isDark),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.card(isDark),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.border(isDark).withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                if (isPaused)
                  const Icon(
                    Icons.pause_circle_filled_rounded,
                    color: AppColors.error,
                    size: 20,
                  )
                else
                  const _BlinkingMicIcon(color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  _formatDuration(recordSeconds),
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: 16,
                    color: AppColors.textPrimary(isDark),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SizedBox(
                    height: 26,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: amplitudes
                          .map(
                            (a) => Container(
                              width: 3,
                              height: (a * 24).clamp(3.0, 24.0),
                              decoration: BoxDecoration(
                                color: waveColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                if (isPaused) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.14),
                      borderRadius: AppRadius.circular,
                    ),
                    child: const Text(
                      'Paused',
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: 11,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              GestureDetector(
                onTap: onDelete,
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: deleteBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.30),
                    ),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: onTogglePause,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: pauseBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border(isDark)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isPaused ? Icons.mic_rounded : Icons.pause_rounded,
                          color: isPaused
                              ? AppColors.primary
                              : AppColors.textPrimary(isDark),
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isPaused ? 'Resume' : 'Pause',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: 15,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onSend,
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.65),
                    ),
                    boxShadow: [
                      AppColors.primaryGlow(opacity: 0.32, blur: 12),
                    ],
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: AppColors.onPrimary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isDark;
  final bool isUploadingImage;
  final bool isRecording;
  final bool isHoldRecording;
  final bool isCancelling;
  final double holdDragY;
  final int recordSeconds;
  final List<double> liveAmplitudes;
  final bool hasPreview;
  final bool isPreviewPlaying;
  final int previewDuration;
  final Duration previewPosition;
  final List<double> previewBars;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onPickEmoji;
  final VoidCallback onMicTap;
  final VoidCallback onHoldStart;
  final ValueChanged<Offset> onHoldMove;
  final VoidCallback onHoldEnd;
  final VoidCallback onStopToPreview;
  final VoidCallback onSendRecording;
  final VoidCallback onCancelRecording;
  final VoidCallback onTogglePreviewPlay;
  final ValueChanged<double> onSeekPreview;
  final VoidCallback onDiscardPreview;
  final VoidCallback onSendPreview;
  final Color surfaceColor;

  const _InputBar({
    required this.controller,
    required this.isDark,
    required this.isUploadingImage,
    required this.isRecording,
    required this.isHoldRecording,
    required this.isCancelling,
    required this.holdDragY,
    required this.recordSeconds,
    required this.liveAmplitudes,
    required this.hasPreview,
    required this.isPreviewPlaying,
    required this.previewDuration,
    required this.previewPosition,
    required this.previewBars,
    required this.onChanged,
    required this.onSend,
    required this.onPickImage,
    required this.onPickEmoji,
    required this.onMicTap,
    required this.onHoldStart,
    required this.onHoldMove,
    required this.onHoldEnd,
    required this.onStopToPreview,
    required this.onSendRecording,
    required this.onCancelRecording,
    required this.onTogglePreviewPlay,
    required this.onSeekPreview,
    required this.onDiscardPreview,
    required this.onSendPreview,
    required this.surfaceColor,
  });

  String _formatRecordDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    if (hasPreview) {
      final totalMs = previewDuration * 1000;
      final progress =
          totalMs > 0 ? (previewPosition.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;
      return Container(
        padding: EdgeInsets.fromLTRB(
          10,
          8,
          10,
          MediaQuery.of(context).padding.bottom + 8,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border(
            top: BorderSide(
              color: AppColors.gold.withValues(alpha: isDark ? 0.20 : 0.28),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: onDiscardPreview,
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
              ),
            ),
            GestureDetector(
              onTap: onTogglePreviewPlay,
              child: Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.14),
                ),
                child: Icon(
                  isPreviewPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
            ),
            AppSpacing.w10,
            Expanded(
              child: VoiceWaveformProgress(
                bars: previewBars.isNotEmpty
                    ? previewBars
                    : List<double>.filled(22, 0.35),
                progress: progress,
                activeColor: AppColors.primary,
                inactiveColor: AppColors.primary.withValues(alpha: 0.28),
                onSeek: onSeekPreview,
              ),
            ),
            AppSpacing.w8,
            AppText(
              title: _formatRecordDuration(
                isPreviewPlaying || previewPosition > Duration.zero
                    ? previewPosition.inSeconds
                    : previewDuration,
              ),
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.xs,
              color: AppColors.textSecondary(isDark),
            ),
            AppSpacing.w8,
            GestureDetector(
              onTap: onSendPreview,
              child: Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.65),
                  ),
                  boxShadow: [AppColors.primaryGlow(opacity: 0.3, blur: 10)],
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: AppColors.onPrimary,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onHorizontalDragUpdate: (isRecording && !isHoldRecording)
          ? (d) {
              if (d.delta.dx < -12) onCancelRecording();
            }
          : null,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          10,
          8,
          10,
          MediaQuery.of(context).padding.bottom + 8,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          border: Border(
            top: BorderSide(
              color: AppColors.gold.withValues(alpha: isDark ? 0.20 : 0.28),
            ),
          ),
        ),
        child: Row(
          children: [
            if (isRecording) ...[
              if (!isHoldRecording)
                IconButton(
                  onPressed: onCancelRecording,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                )
              else ...[
                const SizedBox(width: 6),
                isCancelling
                    ? const _AnimatedTrashIcon(
                        isOpen: true,
                        color: AppColors.error,
                        size: 22,
                      )
                    : const _BlinkingMicIcon(
                        color: AppColors.error,
                        size: 22,
                      ),
                AppSpacing.w8,
              ],
              AppText(
                title: _formatRecordDuration(recordSeconds),
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
              AppSpacing.w10,
              Expanded(
                child: isCancelling
                    ? const AppText(
                        title: 'Release to cancel',
                        fontFamily: AppFonts.urbanistMed,
                        fontSize: AppFontSize.sm,
                        color: AppColors.error,
                        overflow: TextOverflow.ellipsis,
                      )
                    : (isHoldRecording
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 26),
                                child: AppText(
                                  title: '‹ Slide to cancel',
                                  fontFamily: AppFonts.urbanistMed,
                                  fontSize: AppFontSize.sm,
                                  color: AppColors.textSecondary(isDark),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                          : SizedBox(
                              height: 24,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: liveAmplitudes
                                    .map(
                                      (a) => Container(
                                        width: 3,
                                        height: (a * 22).clamp(4.0, 22.0),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            )),
              ),
              if (!isHoldRecording) ...[
                AppSpacing.w6,
                IconButton(
                  onPressed: onStopToPreview,
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Stop & preview',
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    color: AppColors.primary,
                    size: 26,
                  ),
                ),
              ],
            ] else ...[
              IconButton(
                onPressed: isUploadingImage ? null : onPickImage,
                visualDensity: VisualDensity.compact,
                icon: isUploadingImage
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.image_outlined,
                        color: AppColors.textSecondary(isDark),
                      ),
              ),
              IconButton(
                onPressed: onPickEmoji,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.emoji_emotions_outlined,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
              Expanded(
                child: AppTextField(
                  controller: controller,
                  onChanged: onChanged,
                  hintText: 'Message',
                  maxLines: 1,
                  autofocus: false,
                ),
              ),
            ],
            AppSpacing.w8,
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                bool isMicPressed = false;
                return StatefulBuilder(
                  builder: (context, setMicState) {
                    final enlargeMic =
                        !hasText &&
                        (isMicPressed || (isRecording && isHoldRecording));
                    return GestureDetector(
                      onTap: hasText
                          ? onSend
                          : (isRecording
                                ? (isHoldRecording ? null : onSendRecording)
                                : onMicTap),
                      onLongPressDown: hasText || isRecording
                          ? null
                          : (_) => setMicState(() => isMicPressed = true),
                      onLongPressStart: hasText
                          ? null
                          : (_) {
                              setMicState(() => isMicPressed = true);
                              onHoldStart();
                            },
                      onLongPressMoveUpdate: hasText
                          ? null
                          : (details) =>
                              onHoldMove(details.localOffsetFromOrigin),
                      onLongPressEnd: hasText
                          ? null
                          : (_) {
                              setMicState(() => isMicPressed = false);
                              onHoldEnd();
                            },
                      onLongPressCancel: hasText
                          ? null
                          : () {
                              setMicState(() => isMicPressed = false);
                              if (isHoldRecording) onCancelRecording();
                            },
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          if (isRecording && isHoldRecording)
                            Positioned(
                              bottom: 62 + (-holdDragY * 0.25),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surface(isDark),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: AppColors.border(isDark),
                                  ),
                                  boxShadow: [
                                    AppColors.softShadow(
                                      opacity: isDark ? 0.4 : 0.16,
                                      blur: 12,
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_outline_rounded,
                                      size: 18,
                                      color: holdDragY < -35
                                          ? AppColors.primary
                                          : AppColors.textPrimary(isDark),
                                    ),
                                    const SizedBox(height: 2),
                                    Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 16,
                                      color: AppColors.textSecondary(isDark),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Transform.translate(
                            offset: Offset(
                              isCancelling ? -16 : (enlargeMic ? -8 : 0),
                              holdDragY * 0.25,
                            ),
                            child: AnimatedScale(
                              scale: enlargeMic ? 1.55 : 1.0,
                              duration: const Duration(milliseconds: 110),
                              curve: Curves.easeOutBack,
                              child: Container(
                                height: 44,
                                width: 44,
                                decoration: BoxDecoration(
                                  gradient: isCancelling
                                      ? const LinearGradient(
                                          colors: [
                                            AppColors.error,
                                            AppColors.error,
                                          ],
                                        )
                                      : AppColors.primaryGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.gold.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                  boxShadow: [
                                    if (enlargeMic)
                                      BoxShadow(
                                        color: (isCancelling
                                                ? AppColors.error
                                                : AppColors.primary)
                                            .withValues(alpha: 0.35),
                                        blurRadius: 18,
                                        spreadRadius: 4,
                                      )
                                    else
                                      AppColors.primaryGlow(
                                        opacity: 0.30,
                                        blur: 10,
                                      ),
                                  ],
                                ),
                                child: isCancelling
                                    ? const Center(
                                        child: _AnimatedTrashIcon(
                                          isOpen: true,
                                          color: Colors.white,
                                          size: 21,
                                        ),
                                      )
                                    : Icon(
                                        hasText ||
                                                (isRecording &&
                                                    !isHoldRecording)
                                            ? Icons.send_rounded
                                            : Icons.mic_rounded,
                                        color: AppColors.onPrimary,
                                        size: (hasText ||
                                                (isRecording &&
                                                    !isHoldRecording))
                                            ? 18
                                            : (enlargeMic ? 24 : 21),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BlinkingMicIcon extends StatefulWidget {
  final Color color;
  final double size;

  const _BlinkingMicIcon({required this.color, this.size = 22});

  @override
  State<_BlinkingMicIcon> createState() => _BlinkingMicIconState();
}

class _BlinkingMicIconState extends State<_BlinkingMicIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.25, end: 1.0).animate(_controller),
      child: Icon(Icons.mic_rounded, color: widget.color, size: widget.size),
    );
  }
}

class _AnimatedTrashIcon extends StatelessWidget {
  final bool isOpen;
  final Color color;
  final double size;

  const _AnimatedTrashIcon({
    required this.isOpen,
    required this.color,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isOpen ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, t, _) {
        return Transform.scale(
          scale: 1.0 + (t * 0.14),
          child: CustomPaint(
            size: Size(size, size),
            painter: _TrashPainter(color: color, openProgress: t),
          ),
        );
      },
    );
  }
}

class _TrashPainter extends CustomPainter {
  final Color color;
  final double openProgress;

  const _TrashPainter({required this.color, required this.openProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Bin body
    final body = Path()
      ..moveTo(w * 0.24, h * 0.34)
      ..lineTo(w * 0.30, h * 0.86)
      ..quadraticBezierTo(w * 0.31, h * 0.90, w * 0.36, h * 0.90)
      ..lineTo(w * 0.64, h * 0.90)
      ..quadraticBezierTo(w * 0.69, h * 0.90, w * 0.70, h * 0.86)
      ..lineTo(w * 0.76, h * 0.34);
    canvas.drawPath(body, stroke);

    // Inner ribs
    canvas.drawLine(
      Offset(w * 0.43, h * 0.47),
      Offset(w * 0.45, h * 0.77),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.57, h * 0.47),
      Offset(w * 0.55, h * 0.77),
      stroke,
    );

    // Animated lid pivoting from left edge
    canvas.save();
    final pivot = Offset(w * 0.18, h * 0.27 - (openProgress * h * 0.08));
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(-0.62 * openProgress);
    canvas.translate(-pivot.dx, -pivot.dy);

    canvas.drawLine(
      Offset(w * 0.17, h * 0.27),
      Offset(w * 0.83, h * 0.27),
      stroke,
    );
    final handle = Path()
      ..moveTo(w * 0.38, h * 0.27)
      ..lineTo(w * 0.41, h * 0.15)
      ..lineTo(w * 0.59, h * 0.15)
      ..lineTo(w * 0.62, h * 0.27);
    canvas.drawPath(handle, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TrashPainter oldDelegate) =>
      oldDelegate.openProgress != openProgress || oldDelegate.color != color;
}

class _ImagePreviewScreen extends StatefulWidget {
  final File imageFile;
  final String initialCaption;
  final bool isDark;
  const _ImagePreviewScreen({
    required this.imageFile,
    required this.initialCaption,
    required this.isDark,
  });

  @override
  State<_ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<_ImagePreviewScreen> {
  late final TextEditingController _captionController = TextEditingController(
    text: widget.initialCaption,
  );

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.surface(isDark),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: AppColors.gold.withValues(alpha: isDark ? 0.20 : 0.28),
          ),
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary(isDark)),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.black,
                child: Center(
                  child: InteractiveViewer(child: Image.file(widget.imageFile)),
                ),
              ),
            ),
            Container(
              color: AppColors.surface(isDark),
              padding: EdgeInsets.fromLTRB(
                10,
                8,
                10,
                MediaQuery.of(context).padding.bottom + 8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.card(isDark),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _captionController,
                        style: TextStyle(
                          color: AppColors.textPrimary(isDark),
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.sm,
                        ),
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Add a caption…',
                          hintStyle: TextStyle(
                            color: AppColors.textHint(isDark),
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Navigator.of(
                      context,
                    ).pop(_captionController.text.trim()),
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFD82E6F), Color(0xFF9C2566)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB5286B)
                                .withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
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

class _LoveThemePatternPainter extends CustomPainter {
  final bool isDark;

  const _LoveThemePatternPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? const Color(0xFFFF4D8D) : const Color(0xFFFF3B7F))
          .withValues(alpha: isDark ? 0.095 : 0.105)
      ..style = PaintingStyle.fill;

    const stepX = 104.0;
    const stepY = 98.0;

    for (var row = 0; row * stepY < size.height + stepY; row++) {
      final offsetX = row.isOdd ? stepX * 0.5 : 0.0;
      for (var col = -1; col * stepX < size.width + stepX; col++) {
        final cx = col * stepX + offsetX + 28;
        final cy = row * stepY + 28;
        final heartSize = (row + col).isEven ? 19.0 : 14.0;
        final angle = ((row + col) % 3 - 1) * 0.22;

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(angle);
        _drawHeart(canvas, heartSize, paint);
        canvas.restore();
      }
    }
  }

  void _drawHeart(Canvas canvas, double s, Paint paint) {
    final path = Path()
      ..moveTo(0, s * 0.35)
      ..cubicTo(-s * 0.55, -s * 0.2, -s, s * 0.25, 0, s)
      ..cubicTo(s, s * 0.25, s * 0.55, -s * 0.2, 0, s * 0.35)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LoveThemePatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
