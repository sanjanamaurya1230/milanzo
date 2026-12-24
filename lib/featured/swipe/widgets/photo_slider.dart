import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class PhotoSlider extends StatefulWidget {
  final SwipeProfile profile;
  final List<String> photos;
  final VoidCallback onMore;
  final bool? isOnline;
  const PhotoSlider({
    super.key,
    required this.profile,
    required this.photos,
    required this.onMore,
    this.isOnline,
  });

  @override
  State<PhotoSlider> createState() => _PhotoSliderState();
}

class _PhotoSliderState extends State<PhotoSlider> {
  final PageController _controller = PageController();
  final ValueNotifier<int> _page = ValueNotifier(0);

  @override
  void dispose() {
    _controller.dispose();
    _page.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    final clamped = index.clamp(0, widget.photos.length - 1);
    _controller.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: SizedBox(
        width: context.screenWidth,
        height: context.screenWidth * 1.15,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.photos.length,
              onPageChanged: (i) => _page.value = i,
              itemBuilder: (context, i) => Image.network(
                widget.photos[i],
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  color: Colors.grey.shade800,
                  child: const Icon(
                    Icons.person,
                    size: 80,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x33000000),
                    Color(0x00000000),
                    Color(0x66000000),
                  ],
                  stops: [0.0, 0.35, 1.0],
                ),
              ),
            ),
            // Left/right invisible tap zones to move between photos.
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goTo(_page.value - 1),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => _goTo(_page.value + 1),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 14,
              child: ValueListenableBuilder<int>(
                valueListenable: _page,
                builder: (context, current, _) => Row(
                  children: List.generate(
                    widget.photos.length,
                    (i) => Expanded(
                      child: Container(
                        height: 3,
                        margin: EdgeInsets.only(
                          right: i == widget.photos.length - 1 ? 0 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: i <= current
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              top: 28,
              child: _OnlineStatusBadge(
                isOnline: widget.isOnline ?? widget.profile.isOnline,
              ),
            ),
            Positioned(
              right: 14,
              top: 26,
              child: GestureDetector(
                onTap: widget.onMore,
                child: Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.35),
                  ),
                  child: const Icon(
                    Icons.more_horiz_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            // Positioned(
            //   right: 16,
            //   bottom: 16,
            //   child: _ReplyButton(onTap: () => _openReply(context)),
            // ),
          ],
        ),
      ),
    );
  }
}

class _OnlineStatusBadge extends StatelessWidget {
  final bool isOnline;
  const _OnlineStatusBadge({required this.isOnline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: AppRadius.circular,
        border: Border.all(
          color: isOnline
              ? const Color(0xFF22C55E).withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOnline ? const Color(0xFF22C55E) : Colors.white54,
            ),
          ),
          AppSpacing.w6,
          AppText(
            title: isOnline ? 'Online' : 'Offline',
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.xs,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}

