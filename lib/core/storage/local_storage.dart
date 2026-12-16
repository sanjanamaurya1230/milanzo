import 'package:date_your_love/core/constant/hive_keys.dart';
import 'package:date_your_love/core/constant/storage_keys.dart';
import 'package:hive/hive.dart';

class LocalStorage {
  static Box get _box => Hive.box(HiveKeys.settingsBox);

  static Future<void> saveUserId(dynamic userId) async {
    await _box.put(StorageKeys.userId, userId.toString());
  }

  static String? getUserId() {
    return _box.get(StorageKeys.userId);
  }

  static Future<void> saveAuthToken(String token) async {
    await _box.put(StorageKeys.authToken, token);
  }

  static String? getAuthToken() {
    return _box.get(StorageKeys.authToken);
  }

  static Future<void> saveMobile(String mobile) async {
    await _box.put(StorageKeys.mobile, mobile);
  }

  static String? getMobile() {
    return _box.get(StorageKeys.mobile);
  }

  static bool isLoggedIn() {
    final id = getUserId();
    final token = getAuthToken();
    return id != null && id.isNotEmpty && token != null && token.isNotEmpty;
  }

  static Future<void> saveGuestFlag(bool value) async {
    await _box.put(StorageKeys.isGuest, value);
  }

  static bool getGuestFlag() {
    return _box.get(StorageKeys.isGuest, defaultValue: false) as bool;
  }

  static Future<void> saveHasSeenChatSafetyTips(bool value) async {
    await _box.put('has_seen_chat_safety_tips', value);
  }

  static bool getHasSeenChatSafetyTips() {
    final val = _box.get('has_seen_chat_safety_tips');
    if (val is bool) return val;
    return isLoggedIn();
  }

  static Future<void> clear() async {
    await _box.clear();
  }
}