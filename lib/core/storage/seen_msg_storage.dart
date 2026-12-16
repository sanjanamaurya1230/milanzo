import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:hive/hive.dart';

class SeenMatchesStorage {
  static const _boxName = 'seen_matches_box';

  static Box get _box => Hive.box(_boxName);
  static Future<void> init() async {
    if (!Hive.isBoxOpen(_boxName)) {
      await Hive.openBox(_boxName);
    }
  }

  static String? _scopedKey() {
    final userId = LocalStorage.getUserId();
    if (userId == null || userId.isEmpty) return null;
    return 'seen_ids_$userId';
  }

  static String? _initKey() {
    final userId = LocalStorage.getUserId();
    if (userId == null || userId.isEmpty) return null;
    return 'initialized_$userId';
  }

  static bool isSessionInitialized() {
    final key = _initKey();
    if (key == null) return false;
    return (_box.get(key, defaultValue: false) as bool);
  }

  static Future<void> markSessionInitialized() async {
    final key = _initKey();
    if (key == null) return;
    await _box.put(key, true);
  }

  static Set<String> getSeenIds() {
    final key = _scopedKey();
    if (key == null) return {};
    final raw = _box.get(key, defaultValue: <String>[]) as List;
    return raw.map((e) => e.toString()).toSet();
  }

  static bool hasBeenPresented(String id) {
    if (id.isEmpty) return true;
    return getSeenIds().contains(id);
  }

  static Future<void> markSeen(Iterable<String> ids) async {
    final key = _scopedKey();
    if (key == null) return;
    final current = getSeenIds()..addAll(ids);
    await _box.put(key, current.toList());
  }

  static Future<void> seedExistingMatches(Iterable<String> ids) async {
    await markSeen(ids);
    await markSessionInitialized();
  }

  static Future<void> clearUserSession() async {
    final key = _scopedKey();
    final initKey = _initKey();
    if (key != null) await _box.delete(key);
    if (initKey != null) await _box.delete(initKey);
  }
}


