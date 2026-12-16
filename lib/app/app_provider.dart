import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _themePrefsKey = 'app_theme_mode';

Future<ThemeMode> loadPersistedThemeMode() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString(_themePrefsKey);
  return ThemeMode.values.firstWhere(
        (m) => m.name == saved,
    orElse: () => ThemeMode.light,
  );
}

class ThemeNotifier extends Notifier<ThemeMode> {
  final ThemeMode? initial;

  ThemeNotifier({this.initial});

  @override
  ThemeMode build() {
    if (initial != null) return initial!;
    _loadPersisted();
    return ThemeMode.light;
  }

  Future<void> _loadPersisted() async {
    final saved = await loadPersistedThemeMode();
    state = saved;
  }

  Future<void> _persist(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePrefsKey, mode.name);
  }

  void toggleTheme() {
    changeTheme(state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light);
  }

  void changeTheme(ThemeMode mode) {
    state = mode;
    _persist(mode);
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);

final isDarkModeProvider = Provider<bool>((ref) {
  final mode = ref.watch(themeProvider);
  if (mode == ThemeMode.dark) return true;
  if (mode == ThemeMode.light) return false;
  final platformBrightness =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
  return platformBrightness == Brightness.dark;
});

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => const Locale('en');

  void change(Locale locale) {
    state = locale;
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);