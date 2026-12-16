import 'package:date_your_love/core/constant/hive_keys.dart';
import 'package:hive/hive.dart';

class CacheBox {
  static Box get box => Hive.box(HiveKeys.cacheBox);

  static Future<void> open() async {
    await Hive.openBox(HiveKeys.cacheBox);
  }

  static Future<void> cacheData(String key, dynamic data) async {
    await box.put(key, data);
  }

  static dynamic getCachedData(String key) {
    return box.get(key);
  }

  static Future<void> removeData(String key) async {
    await box.delete(key);
  }

  static Future<void> clearCache() async {
    await box.clear();
  }
}