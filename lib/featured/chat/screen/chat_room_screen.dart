import 'dart:async';
import 'dart:io';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
// import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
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
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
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
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();

  StreamSubscription<Map<String, dynamic>>? _typingSub;
  Timer? _typingClearTimer;
  Timer? _typingEmitCooldown;
  Timer? _recordTimer;
  bool _otherIsTyping = false;
  bool _isUploadingImage = false;
  bool _isRecording = false;
  int _recordSeconds = 0;

  late final ChatRoomKey _key = (
    roomId: widget.args.roomId,
    otherUserId: widget.args.otherUser.id,
  );

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(currentOpenChatRoomIdProvider.notifier).state =
          widget.args.roomId;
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Couldn\'t send image. Please try again.'),
          ),
        );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Could not block user. Please try again.'),
        ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Could not unblock user. Please try again.'),
        ),
      );
    }
  }

  Future<void> _handleReportFromChat(bool isDark, String name) async {
    final otherUser = widget.args.otherUser;

    ref.read(chatRoomsProvider.notifier).updateReportStatus(otherUser.id, true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Report submitted. Thanks for keeping the community safe.',
        ),
      ),
    );
  }

  Future<void> _startRecording() async {
    if (_isRecording) return;
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required to record voice'),
          ),
        );
        return;
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}${Platform.pathSeparator}voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: path,
      );

      _recordTimer?.cancel();
      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordSeconds++);
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isRecording = false);
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    try {
      final path = await _recorder.stop();
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopAndSendRecording() async {
    if (!_isRecording) return;
    final duration = _recordSeconds;
    _recordTimer?.cancel();
    _recordTimer = null;

    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }

    if (path == null || duration < 1) {
      if (path != null) {
        final file = File(path);
        if (await file.exists()) await file.delete().catchError((_) => file);
      }
      if (mounted && duration < 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hold longer to record a voice message')),
        );
      }
      return;
    }

    final file = File(path);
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
    _typingSub?.cancel();
    _typingClearTimer?.cancel();
    _typingEmitCooldown?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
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
                _InputBar(
                  controller: _textController,
                  isDark: isDark,
                  isUploadingImage: _isUploadingImage,
                  isRecording: _isRecording,
                  recordSeconds: _recordSeconds,
                  onChanged: _onTextChanged,
                  onSend: _send,
                  onPickImage: _pickImage,
                  onPickEmoji: _openEmojiPicker,
                  onStartRecording: _startRecording,
                  onCancelRecording: _cancelRecording,
                  onSendRecording: _stopAndSendRecording,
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

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isDark;
  final bool isUploadingImage;
  final bool isRecording;
  final int recordSeconds;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onPickImage;
  final VoidCallback onPickEmoji;
  final VoidCallback onStartRecording;
  final VoidCallback onCancelRecording;
  final VoidCallback onSendRecording;
  final Color surfaceColor;

  const _InputBar({
    required this.controller,
    required this.isDark,
    required this.isUploadingImage,
    required this.isRecording,
    required this.recordSeconds,
    required this.onChanged,
    required this.onSend,
    required this.onPickImage,
    required this.onPickEmoji,
    required this.onStartRecording,
    required this.onCancelRecording,
    required this.onSendRecording,
    required this.surfaceColor,
  });

  String _formatRecordDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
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
      child: isRecording
          ? Row(
              children: [
                IconButton(
                  onPressed: onCancelRecording,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  height: 10,
                  width: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                AppSpacing.w8,
                AppText(
                  title: _formatRecordDuration(recordSeconds),
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
                AppSpacing.w10,
                Expanded(
                  child: AppText(
                    title: 'Recording voice…',
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.sm,
                    color: AppColors.textSecondary(isDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppSpacing.w8,
                GestureDetector(
                  onTap: onSendRecording,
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
            )
          : Row(
              children: [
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
                AppSpacing.w8,
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final hasText = value.text.trim().isNotEmpty;
                    return GestureDetector(
                      onTap: hasText ? onSend : onStartRecording,
                      onLongPress: hasText ? null : onStartRecording,
                      child: Container(
                        height: 44,
                        width: 44,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.65),
                          ),
                          boxShadow: [
                            AppColors.primaryGlow(opacity: 0.3, blur: 10),
                          ],
                        ),
                        child: Icon(
                          hasText ? Icons.send_rounded : Icons.mic_rounded,
                          color: AppColors.onPrimary,
                          size: hasText ? 18 : 21,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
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
