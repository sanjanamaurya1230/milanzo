import 'package:flutter/material.dart';

class PlanTierStyle {
  final Color accent;
  final List<Color> cardGradient;
  final List<Color> titleGradient;
  final List<Color> buttonGradient;
  final List<Color> pillGradient;
  final Color pillTextColor;
  final IconData icon;
  final String? tag;

  const PlanTierStyle({
    required this.accent,
    required this.cardGradient,
    required this.titleGradient,
    required this.buttonGradient,
    required this.pillGradient,
    required this.pillTextColor,
    required this.icon,
    this.tag,
  });

  factory PlanTierStyle.fromName(String planName, {required bool isDark}) {
    final lower = planName.toLowerCase();

    if (lower.contains('platinum')) {
      return PlanTierStyle(
        accent: const Color(0xFFFFD66B),
        cardGradient: isDark
            ? const [
                Color(0xFF1A1206),
                Color(0xFF2D1F0B),
                Color(0xFF453011),
              ]
            : const [
                Color(0xFF241908),
                Color(0xFF3A290E),
                Color(0xFF543B14),
              ],
        titleGradient: const [Color(0xFFFFEBA8), Color(0xFFD4A034)],
        buttonGradient: const [Color(0xFFE5B84B), Color(0xFFB5811C)],
        pillGradient: const [
          Color(0xFFE5B84B),
          Color(0xFFFFF3C9),
          Color(0xFFC99226),
        ],
        pillTextColor: const Color(0xFF1B1203),
        icon: Icons.workspace_premium_rounded,
        tag: 'BEST VALUE',
      );
    }

    if (lower.contains('silver')) {
      return PlanTierStyle(
        accent: const Color(0xFFF3CA6B),
        cardGradient: isDark
            ? const [
                Color(0xFF1D1509),
                Color(0xFF30230E),
                Color(0xFF463314),
              ]
            : const [
                Color(0xFF281D0B),
                Color(0xFF3E2D11),
                Color(0xFF574018),
              ],
        titleGradient: const [Color(0xFFFFE9A3), Color(0xFFCFA038)],
        buttonGradient: const [Color(0xFFDFB44E), Color(0xFFAE7C1E)],
        pillGradient: const [
          Color(0xFFE6BE5A),
          Color(0xFFFFF5D4),
          Color(0xFFC7942E),
        ],
        pillTextColor: const Color(0xFF1B1203),
        icon: Icons.auto_awesome_rounded,
      );
    }

    return PlanTierStyle(
      accent: const Color(0xFFFFD460),
      cardGradient: isDark
          ? const [
              Color(0xFF1C1407),
              Color(0xFF31220C),
              Color(0xFF4A3412),
            ]
          : const [
              Color(0xFF261B09),
              Color(0xFF3D2C0F),
              Color(0xFF594016),
            ],
      titleGradient: const [Color(0xFFFFECA8), Color(0xFFD6A132)],
      buttonGradient: const [Color(0xFFE6B94C), Color(0xFFB37E1A)],
      pillGradient: const [
        Color(0xFFE7BC50),
        Color(0xFFFFF4CC),
        Color(0xFFCB9527),
      ],
      pillTextColor: const Color(0xFF1B1203),
      icon: Icons.workspace_premium_rounded,
      tag: lower.contains('gold') ? 'MOST POPULAR' : null,
    );
  }
}
