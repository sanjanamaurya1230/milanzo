import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatThemeOption {
  final String id;
  final String name;
  final IconData icon;

  /// Used for AppBar + bottom input bar background
  final Color Function(bool isDark) surfaceColor;

  /// Used for the center chat area (gradient or solid)
  final List<Color> Function(bool isDark) bgColors;

  /// Small accent color shown in the picker
  final Color Function(bool isDark) swatchColor;

  const ChatThemeOption({
    required this.id,
    required this.name,
    required this.icon,
    required this.surfaceColor,
    required this.bgColors,
    required this.swatchColor,
  });

  BoxDecoration backgroundDecoration(bool isDark) {
    final colors = bgColors(isDark);
    if (colors.length <= 1) {
      return BoxDecoration(color: colors.isNotEmpty ? colors.first : null);
    }
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ),
    );
  }
}

class ChatThemes {
  static final List<ChatThemeOption> all = [
    // 🔑 DEFAULT — exactly your app's existing colors, nothing forced/white.
    ChatThemeOption(
      id: 'classic',
      name: 'Default',
      icon: Icons.chat_bubble_outline_rounded,
      surfaceColor: (d) =>
          d ? const Color(0xFF1A1015) : const Color(0xFFFFF5F8),
      bgColors: (d) => d
          ? [const Color(0xFF1B0E14), const Color(0xFF0E080B)]
          : [
              const Color(0xFFFFF5F8),
              const Color(0xFFFFE9F1),
              const Color(0xFFFFF9FB),
            ],
      swatchColor: (d) => const Color(0xFFF25C90),
    ),
    ChatThemeOption(
      id: 'blush',
      name: 'Blush Romance',
      icon: Icons.favorite_rounded,
      surfaceColor: (d) => d ? const Color(0xFF2A0E17) : const Color(0xFFFFE4EC),
      bgColors: (d) => d
          ? [const Color(0xFF3A1220), const Color(0xFF1C0A10)]
          : [const Color(0xFFFFE4EC), const Color(0xFFFFF3F7)],
      swatchColor: (d) => const Color(0xFFE0577E),
    ),
    ChatThemeOption(
      id: 'sunset',
      name: 'Sunset Love',
      icon: Icons.wb_twilight_rounded,
      surfaceColor: (d) => d ? const Color(0xFF2B160E) : const Color(0xFFFFD6C4),
      bgColors: (d) => d
          ? [const Color(0xFF3A1F14), const Color(0xFF1D0F09)]
          : [const Color(0xFFFFD6C4), const Color(0xFFFFF3E9)],
      swatchColor: (d) => const Color(0xFFE8825A),
    ),
    ChatThemeOption(
      id: 'lavender',
      name: 'Lavender Dream',
      icon: Icons.spa_rounded,
      surfaceColor: (d) => d ? const Color(0xFF1B1428) : const Color(0xFFEDE1FF),
      bgColors: (d) => d
          ? [const Color(0xFF241B36), const Color(0xFF130E1D)]
          : [const Color(0xFFEDE1FF), const Color(0xFFF7F1FF)],
      swatchColor: (d) => const Color(0xFF9B7FD4),
    ),
    ChatThemeOption(
      id: 'roseGold',
      name: 'Rose Gold',
      icon: Icons.diamond_rounded,
      surfaceColor: (d) => d ? const Color(0xFF281713) : const Color(0xFFFFE8E0),
      bgColors: (d) => d
          ? [const Color(0xFF35201C), const Color(0xFF19100E)]
          : [const Color(0xFFFFE8E0), const Color(0xFFFFF6F1)],
      swatchColor: (d) => const Color(0xFFD98C6A),
    ),
    ChatThemeOption(
      id: 'ocean',
      name: 'Ocean Breeze',
      icon: Icons.water_drop_rounded,
      surfaceColor: (d) => d ? const Color(0xFF0C1E28) : const Color(0xFFDFF3FF),
      bgColors: (d) => d
          ? [const Color(0xFF11293A), const Color(0xFF0A1720)]
          : [const Color(0xFFDFF3FF), const Color(0xFFF0FAFF)],
      swatchColor: (d) => const Color(0xFF4FB3D9),
    ),
    ChatThemeOption(
      id: 'mint',
      name: 'Mint Fresh',
      icon: Icons.eco_rounded,
      surfaceColor: (d) => d ? const Color(0xFF0E241C) : const Color(0xFFE2FFF2),
      bgColors: (d) => d
          ? [const Color(0xFF163529), const Color(0xFF0B1A14)]
          : [const Color(0xFFE2FFF2), const Color(0xFFF1FFF9)],
      swatchColor: (d) => const Color(0xFF4FBF8F),
    ),
    ChatThemeOption(
      id: 'midnight',
      name: 'Midnight Gold',
      icon: Icons.nightlight_round,
      surfaceColor: (d) => d ? const Color(0xFF14120A) : const Color(0xFFFFF6DE),
      bgColors: (d) => d
          ? [const Color(0xFF221D0F), const Color(0xFF120F08)]
          : [const Color(0xFFFFF6DE), const Color(0xFFFFFBF0)],
      swatchColor: (d) => const Color(0xFFD9A441),
    ),
  ];

  static ChatThemeOption byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

/// Chat wallpaper choice — saved only on this device (local, not synced).
class ChatThemeNotifier extends Notifier<String> {
  static const _prefsKey = 'selected_chat_theme_id';

  @override
  String build() {
    _restore();
    return 'classic'; // = your original default look
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null) state = saved;
    } catch (_) {}
  }

  Future<void> setTheme(String id) async {
    state = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, id);
    } catch (_) {}
  }
}

final chatThemeProvider = NotifierProvider<ChatThemeNotifier, String>(ChatThemeNotifier.new);