import 'package:flutter/material.dart';

/// Milanzo brand palette (white-label ready).
/// Derived from the logo: rose-pink ribbon, champagne gold, blush background,
/// deep wine text. All names are unchanged, so no other file needs edits.
class AppColors {
  AppColors._();

  // ── Brand / primary (rose pink from the heart ribbon) ──
  static const Color primary = Color(0xFFE0266F);
  static const Color primaryLight = Color(0xFFFF6FA5);
  static const Color primaryDark = Color(0xFFA8124F);

  static const Color gradientStart = Color(0xFFFF4D93);
  static const Color gradientEnd = Color(0xFFC2185B);
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  // ── Splash & silk wave gradients (derived from brand palette) ──
  static const Color splashBgMid = Color(0xFFFFE8F0);
  static const Color splashBgEnd = Color(0xFFFFD3E3);
  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [lightBackground, splashBgMid, splashBgEnd],
    stops: [0.0, 0.55, 1.0],
  );
  static const LinearGradient silkWaveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, primary, gradientEnd],
  );

  // ── Dark hero gradients (deep wine, not pure black) ──
  static const Color duskStart = Color(0xFF000000);
  static const Color duskEnd = Color(0xFF1A1A1A);
  static const LinearGradient duskGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [duskStart, duskEnd],
  );

  static const LinearGradient auroraGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF000000), Color(0xFFA8124F), Color(0xFFFF4D93)],
  );

  // ── Accents ──
  static const Color violet = Color(0xFF9C7A86); // muted mauve accent
  static const Color violetLight = Color(0xFFCDB4BE);
  static const Color gold = Color(0xFFD9A43A); // logo gold: verified / premium
  static const Color goldLight = Color(0xFFF5D98B);
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, goldLight],
  );
  static const Color plum = Color(0xFF0D0D0D); // near-black accent surface
  static const Color deepPurple = Color(0xFF121212); // near-black

  // ── Swipe actions ──
  static const Color like = Color(0xFF2ECC8F); // right swipe / emerald
  static const Color nope = Color(0xFFFF4D6D); // left swipe
  static const Color superLike = Color(0xFFF5B83D); // up swipe / gold
  static const Color rewind = Color(0xFF9C7A86); // mauve rewind

  // ── Status ──
  static const Color success = Color(0xFF2ECC8F);
  static const Color error = Color(0xFFE5384F);
  static const Color warning = Color(0xFFF5A623);
  static const Color info = Color(0xFF9C7A86);
  static const Color online = Color(0xFF2ECC8F);

  // ── Light theme (blush + cream) ──
  static const Color lightBackground = Color(0xFFFFF5F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFF5D6E0);
  static const Color lightTextPrimary = Color(0xFF2A0A14);
  static const Color lightTextSecondary = Color(0xFF7A5564);
  static const Color lightTextHint = Color(0xFFB899A5);
  static const Color lightDivider = Color(0xFFF8E3EA);
  static const Color lightShimmerBase = Color(0xFFF8E3EA);
  static const Color lightShimmerHighlight = Color(0xFFFFFFFF);

  // ── Dark theme (pure black) ──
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
    colors: [Color(0xE6000000), Color(0xE6E0266F)],
  );

  static BoxShadow primaryGlow({double opacity = 0.4, double blur = 26}) {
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

  /// Text color on top of the primary gradient — always white.
  static const Color onPrimary = Colors.white;
}
