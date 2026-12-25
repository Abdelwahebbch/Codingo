import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/cache/cache_store.dart';

/// Applies [CachePolicy]s on top of a [CacheStore], and keeps cached
/// database rows in step with the app's own writes.
///
/// Row keys look like `row|<table>|<id>` and list keys like
/// `rows|<table>|<queries>`; a cached list is `{"total": n, "rows": [..]}`
/// and a row is `{"$id": .., "data": {..}}`, as `DbRow.toMap()` makes.
class CacheManager {
  CacheManager(this._store, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  final CacheStore _store;
  final DateTime Function() _now;

  static final Object _freshZone = Object();

  /// True inside [fresh]: every read goes to the network.
  bool get _bypass => Zone.current[_freshZone] == true;

  /// Runs [body] with every read forced to the network. Cached copies are
  /// updated, but not used as an offline fallback, so a failed refresh
  /// reports the error instead of silently showing old data. Used for
  /// pull-to-refresh.
  Future<T> fresh<T>(Future<T> Function() body) =>
      runZoned(body, zoneValues: {_freshZone: true});

  /// Reads [key] following [policy], calling [fetch] for network data.
  ///
  /// [isOffline] decides whether a fetch error may be answered from the
  /// cache; [isGone] whether it means the data no longer exists (the cached
  /// copy is then dropped).
  Future<Map<String, dynamic>> read({
    required String key,
    required CachePolicy policy,
    required Future<Map<String, dynamic>> Function() fetch,
    required bool Function(Object error) isOffline,
    bool Function(Object error)? isGone,
  }) async {
    final cached = await _store.read(key);
    if (cached != null &&
        policy.prefersCache &&
        !_bypass &&
        cached.ageAt(_now()) < policy.ttl) {
      return cached.value! as Map<String, dynamic>;
    }
    try {
      final value = await fetch();
      await _store.write(key, value);
      return value;
    } catch (error) {
      if (cached != null &&
          !_bypass &&
          isOffline(error) &&
          cached.ageAt(_now()) <= policy.maxStale) {
        debugPrint('CacheManager - offline, serving cached $key');
        return cached.value! as Map<String, dynamic>;
      }
      if (isGone?.call(error) ?? false) await _store.remove(key);
      rethrow;
    }
  }

  // ------------------------------------------------- keeping rows in sync

  static String rowKey(String table, String rowId) => 'row|$table|$rowId';

  static String rowsKey(String table, String querySignature) =>
      'rows|$table|$querySignature';

  /// Applies an update the app just made to every cached copy of the row,
  /// keeping each entry's age (only the written fields are known).
  Future<void> patchRow(
          String table, String rowId, Map<String, dynamic> data) =>
      _changeRow(table, rowId, (row) => _mergeData(row, data));

  /// Like [patchRow], for a number the app added [amount] to.
  Future<void> addToRow(String table, String rowId, String field, int amount) =>
      _changeRow(table, rowId, (row) {
        final value = (row['data'] as Map<String, dynamic>?)?[field];
        if (value is num) _mergeData(row, {field: value + amount});
      });

  Future<void> _changeRow(String table, String rowId,
      void Function(Map<String, dynamic> row) change) async {
    await _rewrite(table, (key, value) {
      if (key == rowKey(table, rowId)) {
        change(value);
        return true;
      }
      if (key.startsWith('rows|$table|')) {
        var changed = false;
        for (final row in value['rows'] as List) {
          if ((row as Map<String, dynamic>)['\$id'] == rowId) {
            change(row);
            changed = true;
          }
        }
        return changed;
      }
      return false;
    });
  }

  /// Removes a deleted row everywhere it is cached.
  Future<void> removeRow(String table, String rowId) async {
    await _store.remove(rowKey(table, rowId));
    await _rewrite(table, (key, value) {
      if (!key.startsWith('rows|$table|')) return false;
      final rows = value['rows'] as List;
      final before = rows.length;
      rows.removeWhere((r) => (r as Map)['\$id'] == rowId);
      if (rows.length == before) return false;
      value['total'] = (value['total'] as int? ?? before) - 1;
      return true;
    });
  }

  /// Drops cached lists of [table] (a new row may belong to any of them).
  Future<void> invalidateLists(String table) async {
    for (final key in await _store.keys()) {
      if (key.startsWith('rows|$table|')) await _store.remove(key);
    }
  }

  /// Drops everything cached for [table].
  Future<void> invalidateTable(String table) async {
    for (final key in await _store.keys()) {
      if (key.startsWith('row|$table|') || key.startsWith('rows|$table|')) {
        await _store.remove(key);
      }
    }
  }

  // --------------------------------------------------------- plain values

  Future<Object?> readValue(String key) async =>
      (await _store.read(key))?.value;

  Future<void> writeValue(String key, Object? value) =>
      _store.write(key, value);

  Future<void> removeValue(String key) => _store.remove(key);

  /// Forgets everything, e.g. on sign-out.
  Future<void> clear() => _store.clear();

  Future<void> _rewrite(
    String table,
    bool Function(String key, Map<String, dynamic> value) change,
  ) async {
    for (final key in await _store.keys()) {
      if (!key.startsWith('row|$table|') && !key.startsWith('rows|$table|')) {
        continue;
      }
      final entry = await _store.read(key);
      if (entry == null) continue;
      final value = entry.value! as Map<String, dynamic>;
      if (change(key, value)) {
        await _store.write(key, value, storedAt: entry.storedAt);
      }
    }
  }

  static void _mergeData(Map<String, dynamic> row, Map<String, dynamic> data) {
    final current = row['data'];
    if (current is Map<String, dynamic>) {
      current.addAll(data);
    } else {
      row['data'] = Map<String, dynamic>.of(data);
    }
  }
}
