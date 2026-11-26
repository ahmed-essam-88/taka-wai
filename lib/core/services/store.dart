import 'dart:convert';
import 'package:hive/hive.dart';

/// Thin wrapper over Hive. Values are stored as JSON strings so no code
/// generation or adapters are needed.
class Store {
  final Box<String> devices;
  final Box<String> settings;
  final Box<String> records;
  final Box<String> progress;
  Store(this.devices, this.settings, this.records, this.progress);

  static Future<Store> open() async => Store(
        await Hive.openBox<String>('devices'),
        await Hive.openBox<String>('settings'),
        await Hive.openBox<String>('records'),
        await Hive.openBox<String>('progress'),
      );

  static Map<String, dynamic>? readMap(Box<String> b, String key) {
    final s = b.get(key);
    if (s == null) return null;
    try {
      final v = jsonDecode(s);
      return v is Map<String, dynamic> ? v : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeMap(
          Box<String> b, String key, Map<String, dynamic> v) =>
      b.put(key, jsonEncode(v));

  Future<void> clearAll() async {
    await devices.clear();
    await settings.clear();
    await records.clear();
    await progress.clear();
  }

  Future<void> clearData() async {
    await devices.clear();
    await records.clear();
    await progress.clear();
  }
}
