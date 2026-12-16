import 'package:date_your_love/featured/profile/model/active_subs_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActiveSubscriptionStorage {
  static const _key = 'active_subscription_v1';

  static Future<ActiveSubscription?> get() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;

    try {
      final sub = ActiveSubscription.decode(raw);
      if (sub.isExpired) {
        await clear();
        return null;
      }
      return sub;
    } catch (_) {
      await clear();
      return null;
    }
  }

  static Future<void> save(ActiveSubscription sub) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, sub.encode());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}