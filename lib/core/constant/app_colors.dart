import 'package:flutter/material.dart';

/// Milanzo brand palette (white-label ready).
///
/// Brand pink: #C61C5D, with SUBTLE gradients (two close shades), so buttons,
/// icons, cards and text stay clearly visible on top.
///
/// Light mode: white / blush base + the brand pink.
/// Dark mode : PURE BLACK / neutral greys; wherever pink appears it is the
///             SAME brand pink as light mode.
///
/// All names are unchanged, so no other file needs edits.
class AppColors {
  AppColors._();

  // ── Brand / primary (#C61C5D) ──
  static const Color primary = Color(0xFFC61C5D);
  static const Color primaryLight = Color(0xFFE0457F);
  static const Color primaryDark = Color(0xFF9A1048);

  // Subtle gradient: two very close shades, not a heavy light→dark sweep.
  static const Color gradientStart = Color(0xFFCF2264);
  static const Color gradientEnd = Color(0xFFB81856);
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  // ── Splash & silk wave gradients (soft, low contrast) ──
  static const Color splashBgMid = Color(0xFFFFEFF4);
  static const Color splashBgEnd = Color(0xFFFFE1EB);
  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [lightBackground, splashBgMid, splashBgEnd],
    stops: [0.0, 0.55, 1.0],
  );
  static const LinearGradient silkWaveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, primary, gradientEnd],
  );

  // ── Dark hero gradients (pure black, no pink tint) ──
  static const Color duskStart = Color(0xFF000000);
  static const Color duskEnd = Color(0xFF1A1A1A);
  static const LinearGradient duskGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [duskStart, duskEnd],
  );

  // Black → brand pink (pink only as the accent end)
  static const LinearGradient auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF000000), Color(0xFF9A1048), Color(0xFFC61C5D)],
  );

  // ── Accents (vibrant) ──
  static const Color violet = Color(0xFF9B2FE0); // rich purple accent
  static const Color violetLight = Color(0xFFC77DFF);
  static const Color gold = Color(0xFFFFB400); // vivid gold: verified / premium
  static const Color goldLight = Color(0xFFFFC933);
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, goldLight],
  );
  static const Color plum = Color(0xFF0D0D0D); // near-black accent surface
  static const Color deepPurple = Color(0xFF121212); // near-black

  // ── Swipe actions ──
  static const Color like = Color(0xFF00C853); // right swipe / green
  static const Color nope = Color(0xFFC61C5D); // left swipe / brand pink
  static const Color superLike = Color(0xFFFFB400); // up swipe / gold
  static const Color rewind = Color(0xFF9B2FE0); // purple rewind

  // ── Status ──
  static const Color success = Color(0xFF00C853);
  static const Color error = Color(0xFFE5173F);
  static const Color warning = Color(0xFFFFA000);
  static const Color info = Color(0xFF1E90FF);
  static const Color online = Color(0xFF00C853);

  // ── Light theme (clean white base so the pink stands out) ──
  static const Color lightBackground = Color(0xFFFFF7F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFF0A0BD);
  static const Color lightTextPrimary = Color(0xFF2A0A14);
  static const Color lightTextSecondary = Color(0xFF8A2F4C);
  static const Color lightTextHint = Color(0xFFC0839A);
  static const Color lightDivider = Color(0xFFF5C2D3);
  static const Color lightShimmerBase = Color(0xFFF3E1E8);
  static const Color lightShimmerHighlight = Color(0xFFFFFFFF);

  // ── Dark theme (pure black, neutral greys) ──
  static const Color darkBackground = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF161616);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color darkBorder = Color(0xFF2C2C2C);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFFA8A8A8);
  static const Color darkTextHint = Color(0xFF636363);
  static const Color darkDivider = Color(0xFF232323);
  static const Color darkShimmerBase = Color(0xFF1C1C1C);
  static const Color darkShimmerHighlight = Color(0xFF2A2A2A);

  // ── Overlays / shadows ──
  static const Color overlay = Color(0x99000000);
  static const Color shadow = Color(0x40000000);
  static const Color transparent = Colors.transparent;

  static const LinearGradient cardScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xCC000000)],
    stops: [0.5, 1.0],
  );

  static const LinearGradient matchOverlay = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xE6000000), Color(0xE6C61C5D)],
  );

  static BoxShadow primaryGlow({double opacity = 0.35, double blur = 24}) {
    return BoxShadow(
      color: primary.withValues(alpha: opacity),
      blurRadius: blur,
      offset: const Offset(0, 10),
    );
  }

  static BoxShadow goldGlow({double opacity = 0.35, double blur = 20}) {
    return BoxShadow(
      color: gold.withValues(alpha: opacity),
      blurRadius: blur,
      offset: const Offset(0, 8),
    );
  }

  static BoxShadow softShadow({double opacity = 0.06, double blur = 20}) {
    return BoxShadow(
      color: const Color(0xFF2A0A14).withValues(alpha: opacity),
      blurRadius: blur,
      offset: const Offset(0, 8),
    );
  }

  // ── Theme-aware helpers ──
  static Color bg(bool isDark) => isDark ? darkBackground : lightBackground;
  static Color surface(bool isDark) => isDark ? darkSurface : lightSurface;
  static Color card(bool isDark) => isDark ? darkCard : lightCard;
  static Color border(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color divider(bool isDark) => isDark ? darkDivider : lightDivider;
  static Color textPrimary(bool isDark) =>
      isDark ? darkTextPrimary : lightTextPrimary;
  static Color textSecondary(bool isDark) =>
      isDark ? darkTextSecondary : lightTextSecondary;
  static Color textHint(bool isDark) => isDark ? darkTextHint : lightTextHint;
  static Color shimmerBase(bool isDark) =>
      isDark ? darkShimmerBase : lightShimmerBase;
  static Color shimmerHighlight(bool isDark) =>
      isDark ? darkShimmerHighlight : lightShimmerHighlight;

  /// Brand pink — the same in light and dark mode.
  static Color brand(bool isDark) => primary;

  /// Text color on top of the primary gradient — always white.
  static const Color onPrimary = Colors.white;
}
