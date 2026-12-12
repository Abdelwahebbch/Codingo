import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/core/error/failures.dart';

void main() {
  late DateTime now;
  late MemoryCacheStore store;
  late CacheManager cache;
  late int fetches;

  setUp(() {
    now = DateTime(2026, 11, 28, 10);
    store = MemoryCacheStore(clock: () => now);
    cache = CacheManager(store, clock: () => now);
    fetches = 0;
  });

  final offline =
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
  final notFound =
      FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
  final serverError =
      FirebaseException(plugin: 'cloud_firestore', code: 'internal');

  Future<Map<String, dynamic>> read(
    CachePolicy policy, {
    Object? error,
    String key = 'row|t|1',
    int value = 1,
  }) {
    return cache.read(
      key: key,
      policy: policy,
      fetch: () async {
        fetches++;
        if (error != null) throw error;
        return {
          '\$id': '1',
          'data': {'v': value}
        };
      },
      isOffline: isOfflineError,
      isGone: (e) => e is FirebaseException && e.code == 'not-found',
    );
  }

  group('cache first', () {
    const policy = CachePolicy.cacheFirst(Duration(minutes: 15));

    test('serves the cached copy while it is fresh', () async {
      await read(policy, value: 1);
      now = now.add(const Duration(minutes: 10));
      expect((await read(policy, value: 2))['data'], {'v': 1});
      expect(fetches, 1);
    });

    test('refetches once the copy is older than the ttl', () async {
      await read(policy, value: 1);
      now = now.add(const Duration(minutes: 16));
      expect((await read(policy, value: 2))['data'], {'v': 2});
      expect(fetches, 2);
    });

    test('fresh() bypasses the cache and updates it', () async {
      await read(policy, value: 1);
      await cache.fresh(() => read(policy, value: 2));
      expect(fetches, 2);
      expect((await read(policy, value: 3))['data'], {'v': 2});
    });
  });

  group('network first', () {
    const policy = CachePolicy.networkFirst(maxStale: Duration(days: 7));

    test('always asks the network when online', () async {
      await read(policy, value: 1);
      expect((await read(policy, value: 2))['data'], {'v': 2});
      expect(fetches, 2);
    });

    test('falls back to the cached copy when offline', () async {
      await read(policy, value: 1);
      now = now.add(const Duration(days: 2));
      expect((await read(policy, error: offline))['data'], {'v': 1});
    });

    test('does not serve copies older than maxStale', () async {
      await read(policy, value: 1);
      now = now.add(const Duration(days: 8));
      await expectLater(read(policy, error: offline), throwsA(offline));
    });

    test('rethrows server errors instead of hiding them', () async {
      await read(policy, value: 1);
      await expectLater(read(policy, error: serverError), throwsA(serverError));
    });

    test('offline with nothing cached rethrows', () async {
      await expectLater(read(policy, error: offline), throwsA(offline));
    });

    test('a 404 drops the cached copy', () async {
      await read(policy, value: 1);
      await expectLater(read(policy, error: notFound), throwsA(notFound));
      expect(await store.read('row|t|1'), isNull);
    });

    test('fresh() reports offline instead of serving old data', () async {
      await read(policy, value: 1);
      await expectLater(
          cache.fresh(() => read(policy, error: offline)), throwsA(offline));
    });
  });

  test('callers get their own copy of cached data', () async {
    const policy = CachePolicy.cacheFirst(Duration(hours: 1));
    final first = await read(policy);
    (first['data'] as Map)['v'] = 99;
    expect((await read(policy))['data'], {'v': 1});
  });

  group('keeping rows in sync with writes', () {
    final row = {
      '\$id': 'm1',
      'data': {'title': 'A', 'isCompleted': false}
    };
    final other = {
      '\$id': 'm2',
      'data': {'title': 'B', 'isCompleted': false}
    };

    setUp(() async {
      await store.write(CacheManager.rowKey('missions', 'm1'), row);
      await store.write(CacheManager.rowsKey('missions', '["today"]'), {
        'total': 2,
        'rows': [row, other],
      });
      await store.write(CacheManager.rowKey('party', 'p1'), {'\$id': 'p1'});
    });

    Future<Map<String, dynamic>> stored(String key) async =>
        (await store.read(key))!.value! as Map<String, dynamic>;

    test('patchRow updates the row and lists containing it', () async {
      now = now.add(const Duration(minutes: 3));
      await cache.patchRow('missions', 'm1', {'isCompleted': true});

      final single = await stored(CacheManager.rowKey('missions', 'm1'));
      expect(single['data'], {'title': 'A', 'isCompleted': true});
      final list = await stored(CacheManager.rowsKey('missions', '["today"]'));
      expect((list['rows'] as List).map((r) => r['data']['isCompleted']),
          [true, false]);
      // The entry keeps its age: only the written fields are known.
      final entry = await store.read(CacheManager.rowKey('missions', 'm1'));
      expect(entry!.storedAt, DateTime(2026, 11, 28, 10));
    });

    test('removeRow deletes the row and updates list totals', () async {
      await cache.removeRow('missions', 'm1');
      expect(await store.read(CacheManager.rowKey('missions', 'm1')), isNull);
      final list = await stored(CacheManager.rowsKey('missions', '["today"]'));
      expect(list['total'], 1);
      expect((list['rows'] as List).single['\$id'], 'm2');
    });

    test('invalidateLists drops lists of that table only', () async {
      await cache.invalidateLists('missions');
      expect(await store.keys(),
          unorderedEquals(['row|missions|m1', 'row|party|p1']));
    });

    test('invalidateTable drops rows and lists of that table', () async {
      await cache.invalidateTable('missions');
      expect(await store.keys(), ['row|party|p1']);
    });

    test('clear forgets everything', () async {
      await cache.clear();
      expect(await store.keys(), isEmpty);
    });
  });

  test('network errors map to NetworkFailure', () {
    expect(mapFirebaseException(offline), isA<NetworkFailure>());
    expect(mapFirebaseException(notFound), isA<NotFoundFailure>());
    expect(isOfflineError(const NetworkFailure()), isTrue);
    expect(isOfflineError(serverError), isFalse);
  });
}
