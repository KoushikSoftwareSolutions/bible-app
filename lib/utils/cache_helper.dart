import 'package:get_storage/get_storage.dart';
import 'storage_helper.dart';

/// Simple GetStorage-backed cache with optional TTL (seconds).
class CacheHelper {
  static final GetStorage _box = GetStorage();
  // In-memory fallback when persistent storage isn't available.
  static final Map<String, Map<String, dynamic>> _memCache = {};

  static String _makeKey(String key) => 'cache_$key';

  /// Build a canonical cache key from a prefix and optional query params.
  static String buildKey(String prefix, [Map<String, dynamic>? qp]) {
    if (qp == null || qp.isEmpty) return prefix;
    final pairs = qp.entries.map((e) => '${e.key}=${e.value}').toList()..sort();
    return '$prefix::${pairs.join('&')}';
  }

  /// Read cached value. Returns null if not present or expired.
  static dynamic read(String key) {
    final k = _makeKey(key);
    final raw = StorageHelper.isAvailable ? _box.read(k) : _memCache[k];
    if (raw == null) return null;
    if (raw is Map) {
      final ts = raw['ts'] as int?;
      final ttl = raw['ttl'] as int?; // seconds
      if (ts != null && ttl != null) {
        final age = DateTime.now().millisecondsSinceEpoch - ts;
        if (age > ttl * 1000) {
          if (StorageHelper.isAvailable) {
            _box.remove(k);
          } else {
            _memCache.remove(k);
          }
          return null;
        }
      }
      return raw['value'];
    }
    return raw;
  }

  /// Write value with optional TTL.
  static void write(String key, dynamic value, {Duration? ttl}) {
    final k = _makeKey(key);
    final map = {
      'value': value,
      'ts': DateTime.now().millisecondsSinceEpoch,
      'ttl': ttl?.inSeconds,
    };
    if (StorageHelper.isAvailable) {
      _box.write(k, map);
    } else {
      _memCache[k] = map;
    }
  }

  static void remove(String key) {
    final k = _makeKey(key);
    if (StorageHelper.isAvailable) {
      _box.remove(k);
    } else {
      _memCache.remove(k);
    }
  }
}
