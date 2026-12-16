import 'package:date_your_love/core/constant/hive_keys.dart';
import 'package:hive/hive.dart';

class UserBox {
  static Box get box => Hive.box(HiveKeys.userBox);

  static Future<void> open() async {
    await Hive.openBox(HiveKeys.userBox);
  }

  static Future<void> setToken(String token) async {
    await box.put('token', token);
  }

  static String? get token => box.get('token');

  static Future<void> setUserId(String userId) async {
    await box.put('userId', userId);
  }

  static String? get userId => box.get('userId');

  static Future<void> setUserProfile(Map<String, dynamic> profile) async {
    await box.put('profile', profile);
  }

  static Map<String, dynamic>? get userProfile =>
      box.get('profile') != null ? Map<String, dynamic>.from(box.get('profile')) : null;

  static bool get isLoggedIn => token != null;

  static Future<void> logout() async {
    await box.clear();
  }
}