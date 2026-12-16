import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/widgets/first_imp_first_screen.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class SendMessageScreen extends StatefulWidget {
  final SwipeProfile profile;
  final List<String> photos;
  const SendMessageScreen({
    super.key,
    required this.profile,
    required this.photos,
  });

  @override
  State<SendMessageScreen> createState() => _SendMessageScreenState();
}

class _SendMessageScreenState extends State<SendMessageScreen> {
  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<bool> _canSend = ValueNotifier(false);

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

  void _onSend() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FirstImpressionOfferScreen(
          profile: widget.profile,
          message: _controller.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = widget.profile;
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.screenWidth*0.032),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppBackButton(),
              AppSpacing.h12,
               AppText(
                title: 'Up to 5x your chances to match',
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.sm,
                color: Color(0xFF8FB4FF),
              ),
              AppSpacing.h6,
               AppText(
                 title: "Stand out with First Impressions. Send a message. See if it's a match.",
                   fontFamily: AppFonts.frauncesSemiBold,
                   fontSize: AppFontSize.xxl,
                   color: AppColors.textPrimary(isDark),
                   height: 1.3,
               ),
              AppSpacing.h18,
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
                         title:  '1/${widget.photos.length}',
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
  final VoidCallback onSend;
  const _MessageBar({
    required this.controller,
    required this.canSend,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: controller,
              hintText: 'Send a Message...',
            ),
          ),
          AppSpacing.w10,
          ValueListenableBuilder<bool>(
            valueListenable: canSend,
            builder: (context, enabled, _) => GestureDetector(
              onTap: enabled ? onSend : null,
              child: CircleAvatar(
                radius: 22,
                backgroundColor: enabled
                    ? AppColors.primary
                    : const Color(0xFF3A4150),
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
