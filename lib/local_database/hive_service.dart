

import 'package:date_your_love/local_database/adaptors.dart';
import 'package:date_your_love/local_database/boxes/cache_box.dart';
import 'package:date_your_love/local_database/boxes/setting_box.dart';
import 'package:date_your_love/local_database/boxes/user_box.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HiveService {
  static final HiveService _instance = HiveService._internal();
  factory HiveService() => _instance;
  HiveService._internal();

  static Future<void> init() async {
    await Hive.initFlutter();
    HiveAdapters.register();
    await SettingBox.open();
    await UserBox.open();
    await CacheBox.open();
  }

  /// Generic method to add data to a box
  Future<void> addData<T>(String boxName, T data) async {
    var box = await Hive.openBox<T>(boxName);
    await box.add(data);
  }

  /// Generic method to put data to a box (replaces if key exists)
  Future<void> putData<T>(String boxName, dynamic key, T data) async {
    var box = await Hive.openBox<T>(boxName);
    await box.put(key, data);
  }

  /// Generic method to get data from a box
  Future<T?> getData<T>(String boxName, dynamic key) async {
    var box = await Hive.openBox<T>(boxName);
    return box.get(key);
  }

  /// Generic method to get all data from a box
  Future<List<T>> getAllData<T>(String boxName) async {
    var box = await Hive.openBox<T>(boxName);
    return box.values.toList();
  }

  /// Generic method to delete data from a box
  Future<void> deleteData<T>(String boxName, dynamic key) async {
    var box = await Hive.openBox<T>(boxName);
    await box.delete(key);
  }

  /// Generic method to clear a box
  Future<void> clearBox<T>(String boxName) async {
    var box = await Hive.openBox<T>(boxName);
    await box.clear();
  }

  /// Check if box is open
  bool isBoxOpen(String boxName) {
    return Hive.isBoxOpen(boxName);
  }
}