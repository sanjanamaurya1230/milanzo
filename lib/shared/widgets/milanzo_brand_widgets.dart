import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:flutter/material.dart';

/// Gold-framed Milanzo logo badge with cropped corners and soft brand glow.
class MilanzoLogoBadge extends StatelessWidget {
  final double size;
  final double glowOpacity;

  const MilanzoLogoBadge({
    super.key,
    required this.size,
    this.glowOpacity = 0.35,
  });

  @override
  Widget build(BuildContext context) {
    final outerRadius = size * 0.24;
    final borderThickness = (size * 0.025).clamp(1.8, 4.0);

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderThickness),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(outerRadius),
        gradient: AppColors.goldGradient,
        boxShadow: [
          AppColors.goldGlow(opacity: glowOpacity, blur: size * 0.16),
          AppColors.primaryGlow(opacity: glowOpacity * 0.65, blur: size * 0.20),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(outerRadius - borderThickness),
        child: Transform.scale(
          scale: 1.07,
          child: Image.asset(
            'assets/app_logo.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

/// Text-free Milanzo M-crown emblem with transparent background.
class MilanzoEmblemBadge extends StatelessWidget {
  final double size;

  const MilanzoEmblemBadge({
    super.key,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/app_logo_emblem.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

/// Soft radial ambient glow used behind hero sections and splash screens.
class AmbientGlow extends StatelessWidget {
  final double size;
  final Color color;

  const AmbientGlow({super.key, required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// Decorative rose-pink & gold intertwined hearts divider matching the logo.
class IntertwinedHeartsDivider extends StatelessWidget {
  final double lineWidth;

  const IntertwinedHeartsDivider({super.key, required this.lineWidth});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: lineWidth,
          height: 1.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.gold.withValues(alpha: 0.0),
                AppColors.gold.withValues(alpha: 0.75),
              ],
            ),
          ),
        ),
        AppSpacing.w10,
        const SizedBox(
          width: 30,
          height: AppSizes.iconSm,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 1,
                child: Icon(
                  Icons.favorite_rounded,
                  size: AppSizes.iconXs + 1,
                  color: AppColors.primary,
                ),
              ),
              Positioned(
                right: 1,
                child: Icon(
                  Icons.favorite_border_rounded,
                  size: AppSizes.iconXs + 1,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ),
        AppSpacing.w10,
        Container(
          width: lineWidth,
          height: 1.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.gold.withValues(alpha: 0.75),
                AppColors.gold.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Three animated pulsing dots for splash/loading states.
class PulsingDots extends StatelessWidget {
  final AnimationController controller;
  final double dotSize;

  const PulsingDots({
    super.key,
    required this.controller,
    required this.dotSize,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final phase = (controller.value + index * 0.25) % 1.0;
            final active =
                0.35 + 0.65 * (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
            return Container(
              margin: EdgeInsets.symmetric(horizontal: dotSize * 0.5),
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onPrimary.withValues(alpha: active),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.22),
                    blurRadius: 6,
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}

/// Bottom rose-pink silk wave with a champagne-gold crest.
class BottomSilkWave extends StatelessWidget {
  final double height;

  const BottomSilkWave({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: BottomSilkWavePainter(),
        size: Size.infinite,
      ),
    );
  }
}

/// CustomPainter for the Milanzo rose-pink silk wave and gold rim.
class BottomSilkWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wavePath = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.12,
        size.width * 0.56,
        size.height * 0.38,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.62,
        size.width,
        size.height * 0.24,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = AppColors.silkWaveGradient.createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawPath(wavePath, fillPaint);

    final crestPath = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.12,
        size.width * 0.56,
        size.height * 0.38,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.62,
        size.width,
        size.height * 0.24,
      );

    final crestPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..shader = LinearGradient(
        colors: [
          AppColors.goldLight.withValues(alpha: 0.5),
          AppColors.gold.withValues(alpha: 0.85),
          AppColors.goldLight.withValues(alpha: 0.5),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(crestPath, crestPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
