import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 11, 28);

  PersistentCacheStore newStore([DateTime? at]) =>
      PersistentCacheStore(clock: () => at ?? now);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('entries survive a restart', () async {
    await newStore().write('row|t|1', {'a': 1});
    final reopened = newStore();
    final entry = await reopened.read('row|t|1');
    expect(entry!.value, {'a': 1});
    expect(entry.storedAt, now);
  });

  test('entries older than maxAge are pruned on load', () async {
    await newStore().write('old', 1);
    final later = newStore(now.add(const Duration(days: 31)));
    expect(await later.read('old'), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('entries from an older cache version are discarded', () async {
    SharedPreferences.setMockInitialValues({
      'codingo.cache.v0.row|t|1': jsonEncode({'t': 0, 'd': 1}),
      'unrelated.setting': 'kept',
    });
    expect(await newStore().keys(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'unrelated.setting'});
  });

  test('clear removes only cache entries', () async {
    SharedPreferences.setMockInitialValues({'unrelated.setting': 'kept'});
    final store = newStore();
    await store.write('a', 1);
    await store.write('b', 2);
    await store.clear();
    expect(await newStore().keys(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'unrelated.setting'});
  });
}
