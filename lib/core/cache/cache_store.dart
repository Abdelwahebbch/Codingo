import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A cached JSON value and when it was stored.
class CacheEntry {
  const CacheEntry(this.json, this.storedAt);

  /// The value, JSON-encoded. Decoding on every read hands callers their own
  /// copy, so they can never mutate what is cached.
  final String json;
  final DateTime storedAt;

  Object? get value => jsonDecode(json);

  Duration ageAt(DateTime now) => now.difference(storedAt);
}

/// Key-value storage for cached JSON values.
abstract interface class CacheStore {
  Future<CacheEntry?> read(String key);

  /// Stores [value] (anything `jsonEncode` accepts).
  Future<void> write(String key, Object? value, {DateTime? storedAt});

  Future<void> remove(String key);

  Future<Iterable<String>> keys();

  Future<void> clear();
}

/// Keeps entries in memory only; used in tests and as the hot layer of
/// [PersistentCacheStore].
class MemoryCacheStore implements CacheStore {
  MemoryCacheStore({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;
  final _entries = <String, CacheEntry>{};

  @override
  Future<CacheEntry?> read(String key) async => _entries[key];

  @override
  Future<void> write(String key, Object? value, {DateTime? storedAt}) async {
    _entries[key] = CacheEntry(jsonEncode(value), storedAt ?? _now());
  }

  @override
  Future<void> remove(String key) async => _entries.remove(key);

  @override
  Future<Iterable<String>> keys() async => List.of(_entries.keys);

  @override
  Future<void> clear() async => _entries.clear();
}

/// Memory cache backed by shared preferences, so entries survive restarts.
///
/// Everything is loaded into memory on first use; writes go to both.
/// Entries older than [maxAge] are dropped when loading. Bump [_version]
/// whenever the cached data's shape changes, to discard old entries.
class PersistentCacheStore implements CacheStore {
  PersistentCacheStore({
    Future<SharedPreferences> Function()? preferences,
    DateTime Function()? clock,
    this.maxAge = const Duration(days: 30),
  })  : _preferences = preferences ?? SharedPreferences.getInstance,
        _now = clock ?? DateTime.now;

  static const _version = 1;
  static const _prefix = 'codingo.cache.v$_version.';
  static const _anyVersion = 'codingo.cache.v';

  final Future<SharedPreferences> Function() _preferences;
  final DateTime Function() _now;
  final Duration maxAge;

  late final MemoryCacheStore _memory = MemoryCacheStore(clock: _now);
  Future<SharedPreferences>? _loading;

  Future<SharedPreferences> _ready() => _loading ??= _load();

  Future<SharedPreferences> _load() async {
    final prefs = await _preferences();
    for (final key in prefs.getKeys().toList()) {
      if (!key.startsWith(_anyVersion)) continue;
      if (!key.startsWith(_prefix)) {
        await prefs.remove(key); // an older cache format
        continue;
      }
      try {
        final stored =
            jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;
        final storedAt =
            DateTime.fromMillisecondsSinceEpoch(stored['t'] as int);
        if (_now().difference(storedAt) > maxAge) {
          await prefs.remove(key);
          continue;
        }
        await _memory.write(key.substring(_prefix.length), stored['d'],
            storedAt: storedAt);
      } catch (e) {
        debugPrint('PersistentCacheStore - dropping unreadable $key: $e');
        await prefs.remove(key);
      }
    }
    return prefs;
  }

  @override
  Future<CacheEntry?> read(String key) async {
    await _ready();
    return _memory.read(key);
  }

  @override
  Future<void> write(String key, Object? value, {DateTime? storedAt}) async {
    final prefs = await _ready();
    final at = storedAt ?? _now();
    await _memory.write(key, value, storedAt: at);
    await prefs.setString(
      '$_prefix$key',
      jsonEncode({'t': at.millisecondsSinceEpoch, 'd': value}),
    );
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await _ready();
    await _memory.remove(key);
    await prefs.remove('$_prefix$key');
  }

  @override
  Future<Iterable<String>> keys() async {
    await _ready();
    return _memory.keys();
  }

  @override
  Future<void> clear() async {
    final prefs = await _ready();
    for (final key in await _memory.keys()) {
      await prefs.remove('$_prefix$key');
    }
    await _memory.clear();
  }
}
