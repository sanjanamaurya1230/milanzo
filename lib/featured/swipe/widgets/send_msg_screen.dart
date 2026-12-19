import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/chat/repository/chat_repo.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/widgets/swipe_prompt_sheet.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SendMessageScreen extends ConsumerStatefulWidget {
  final SwipeProfile profile;
  final List<String> photos;
  const SendMessageScreen({
    super.key,
    required this.profile,
    required this.photos,
  });

  @override
  ConsumerState<SendMessageScreen> createState() => _SendMessageScreenState();
}

class _SendMessageScreenState extends ConsumerState<SendMessageScreen> {
  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<bool> _canSend = ValueNotifier(false);
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(
      () => _canSend.value = _controller.text.trim().isNotEmpty,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _canSend.dispose();
    super.dispose();
  }

  Future<void> _onSend() async {
    if (_isSending) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final profile = ref.read(profileProvider).value;
    final isActivePlan = profile?.isActivePlan == true;
    final freeRemaining = profile?.freeMessagesRemaining ?? 0;

    if (!isActivePlan && freeRemaining <= 0) {
      await showSubscriptionPromptSheet(context, isSuperlike: false);
      return;
    }

    final receiverId = int.tryParse(widget.profile.id) ?? 0;
    if (receiverId <= 0) return;

    final rooms = ref.read(chatRoomsProvider).value ?? const <ChatRoom>[];
    final existingRoom =
        rooms.where((r) => r.otherUser.id == receiverId).firstOrNull;

    setState(() => _isSending = true);
    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            roomId: existingRoom?.roomId,
            receiverId: receiverId,
            message: text,
          );
      if (!mounted) return;
      ref.read(profileProvider.notifier).decrementFreeMessages();
      ref.read(chatRoomsProvider.notifier).silentRefresh();
      AppToast.success(context, 'Message sent to ${widget.profile.name}!');
      Navigator.of(context).pop();
    } on ChatSendForbiddenException {
      if (!mounted) return;
      ref.read(profileProvider.notifier).markFreeMessagesExhausted();
      await showSubscriptionPromptSheet(context, isSuperlike: false);
    } on ChatSendException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, 'Could not send message. Please try again.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = widget.profile;
    final myProfile = ref.watch(profileProvider).value;
    final isActivePlan = myProfile?.isActivePlan == true;
    final freeRemaining = myProfile?.freeMessagesRemaining ?? 0;
    final canSendMessage = isActivePlan || freeRemaining > 0;

    final statusText = isActivePlan
        ? 'Unlimited messages included with your plan'
        : (freeRemaining > 0
            ? '$freeRemaining free message${freeRemaining == 1 ? '' : 's'} left • Send directly to ${p.name}'
            : '0 free messages left • Buy a plan to message ${p.name}');

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.screenWidth * 0.032),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppBackButton(),
              AppSpacing.h12,
              const AppText(
                title: 'Up to 5x your chances to match',
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.sm,
                color: Color(0xFF8FB4FF),
              ),
              AppSpacing.h6,
              AppText(
                title:
                    "Stand out with First Impressions. Send a message. See if it's a match.",
                fontFamily: AppFonts.frauncesSemiBold,
                fontSize: AppFontSize.xxl,
                color: AppColors.textPrimary(isDark),
                height: 1.3,
              ),
              AppSpacing.h10,
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: (canSendMessage
                          ? AppColors.primary
                          : AppColors.warning)
                      .withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: AppRadius.md,
                  border: Border.all(
                    color: (canSendMessage
                            ? AppColors.primary
                            : AppColors.warning)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      canSendMessage
                          ? Icons.bolt_rounded
                          : Icons.lock_outline_rounded,
                      size: 16,
                      color: canSendMessage
                          ? AppColors.primary
                          : AppColors.warning,
                    ),
                    AppSpacing.w8,
                    Expanded(
                      child: AppText(
                        title: statusText,
                        fontFamily: AppFonts.urbanistSemiBold,
                        fontSize: AppFontSize.xs,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    if (!canSendMessage)
                      GestureDetector(
                        onTap: () => showSubscriptionPromptSheet(
                          context,
                          isSuperlike: false,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: AppRadius.circular,
                          ),
                          child: const AppText(
                            title: 'Buy Plan',
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              AppSpacing.h14,
              Expanded(
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.network(
                        p.imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            Container(color: Colors.grey.shade800),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppText(
                          title: '1/${widget.photos.length}',
                          fontFamily: AppFonts.urbanistSemiBold,
                          fontSize: AppFontSize.xs,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _MessageBar(
                controller: _controller,
                canSend: _canSend,
                isSending: _isSending,
                canSendMessage: canSendMessage,
                onSend: _onSend,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueNotifier<bool> canSend;
  final bool isSending;
  final bool canSendMessage;
  final VoidCallback onSend;

  const _MessageBar({
    required this.controller,
    required this.canSend,
    required this.isSending,
    required this.canSendMessage,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 14),
      child: Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: controller,
              hintText: canSendMessage
                  ? 'Type a message…'
                  : 'Buy a plan to send a message…',
              enabled: canSendMessage && !isSending,
            ),
          ),
          AppSpacing.w10,
          ValueListenableBuilder<bool>(
            valueListenable: canSend,
            builder: (context, enabled, _) => GestureDetector(
              onTap: (enabled && !isSending) || !canSendMessage ? onSend : null,
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: (enabled || !canSendMessage)
                      ? AppColors.primaryGradient
                      : null,
                  color: (enabled || !canSendMessage)
                      ? null
                      : AppColors.primary.withValues(alpha: 0.35),
                  borderRadius: AppRadius.circular,
                ),
                child: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : AppText(
                        title: canSendMessage ? 'Send' : 'Plans',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.sm,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
