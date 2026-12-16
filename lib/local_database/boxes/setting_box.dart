import 'package:date_your_love/core/constant/hive_keys.dart';
import 'package:hive/hive.dart';

class SettingBox {
  static Box get box => Hive.box(HiveKeys.settingsBox);

  static Future<void> open() async {
    await Hive.openBox(HiveKeys.settingsBox);
  }

  static Future<void> setDarkMode(bool isDark) async {
    await box.put('isDarkMode', isDark);
  }

  static bool get isDarkMode => box.get('isDarkMode', defaultValue: false);

  static Future<void> setLanguage(String languageCode) async {
    await box.put('language', languageCode);
  }

  static String get language => box.get('language', defaultValue: 'en');

  static Future<void> clear() async {
    await box.clear();
  }
}