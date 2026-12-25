import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreDatabase db;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    db = FirestoreDatabase(firestore, CacheManager(MemoryCacheStore()));
  });

  test('creates, reads, updates and deletes a row', () async {
    await db.createRow(tableId: 't', rowId: 'a', data: {'v': 1});
    final row = await db.getRow(tableId: 't', rowId: 'a');
    expect(row.data['v'], 1);
    expect(DateTime.parse(row.data['createdAt'] as String).isUtc, isTrue);

    await db.updateRow(tableId: 't', rowId: 'a', data: {'v': 2});
    expect((await db.getRow(tableId: 't', rowId: 'a')).data['v'], 2);

    await db.deleteRow(tableId: 't', rowId: 'a');
    await expectLater(
        db.getRow(tableId: 't', rowId: 'a'), throwsA(isA<NotFoundFailure>()));
  });

  test('creating an existing row is a conflict and keeps it', () async {
    await db.createRow(tableId: 't', rowId: 'a', data: {'v': 1});
    await expectLater(db.createRow(tableId: 't', rowId: 'a', data: {'v': 2}),
        throwsA(isA<ConflictFailure>()));
    expect((await db.getRow(tableId: 't', rowId: 'a')).data['v'], 1);
  });

  test('filters rows and keeps cached lists in step with writes', () async {
    const query = RowQuery(equal: {'owner': 'me'});
    await db.createRow(tableId: 't', rowId: 'a', data: {'owner': 'me', 'v': 1});
    await db
        .createRow(tableId: 't', rowId: 'b', data: {'owner': 'you', 'v': 1});

    Future<List<DbRow>> read() =>
        db.getRows(tableId: 't', query: query, cache: CachePolicy.userOwned);
    expect((await read()).map((r) => r.id), ['a']);

    await db.updateRow(tableId: 't', rowId: 'a', data: {'v': 2});
    expect((await read()).single.data['v'], 2);
  });

  test('a cached count survives row updates', () async {
    await db.createRow(tableId: 't', rowId: 'a', data: {'xp': 10});
    await db.createRow(tableId: 't', rowId: 'b', data: {'xp': 30});
    Future<int> count() => db.countRows(
          tableId: 't',
          query: const RowQuery(greaterThan: {'xp': 20}),
          cache: CachePolicy.rank,
        );
    expect(await count(), 1);
    await db.updateRow(tableId: 't', rowId: 'a', data: {'xp': 40});
    expect(await count(), 1);
  });

  test('adding to a number keeps what others added meanwhile', () async {
    await db.createRow(tableId: 't', rowId: 'a', data: {'xp': 10, 'v': 1});
    Future<Object?> cached() async =>
        (await db.getRow(tableId: 't', rowId: 'a', cache: CachePolicy.rank))
            .data['xp'];
    expect(await cached(), 10);

    // A Cloud Function gives XP that this device does not know about.
    await firestore.collection('t').doc('a').update({'xp': 60});
    await db.addToField(tableId: 't', rowId: 'a', field: 'xp', amount: 5);
    expect((await db.getRow(tableId: 't', rowId: 'a')).data['xp'], 65);
    expect(await cached(), 15, reason: 'the cached copy moves by as much');
  });

  test('watches matching rows', () async {
    await db.createRow(tableId: 't', rowId: 'a', data: {'owner': 'me'});
    final events = <String>[];
    final subscription = db
        .watchRows(tableId: 't', query: const RowQuery(equal: {'owner': 'me'}))
        .listen((e) => events.add('${e.type.name} ${e.row.id}'));
    await pumpEventQueue();
    await db.createRow(tableId: 't', rowId: 'b', data: {'owner': 'me'});
    await pumpEventQueue();
    await db.deleteRow(tableId: 't', rowId: 'a');
    await pumpEventQueue();
    await subscription.cancel();
    expect(events, ['create a', 'create b', 'delete a']);
  });

  test('watches a single row', () async {
    final events = <String>[];
    final subscription = db
        .watchRows(tableId: 't', rowId: 'a')
        .listen((e) => events.add('${e.type.name} ${e.row.data['v']}'));
    await pumpEventQueue();
    expect(events, isEmpty, reason: 'the row does not exist yet');
    await db.createRow(tableId: 't', rowId: 'a', data: {'v': 1});
    await pumpEventQueue();
    await db.updateRow(tableId: 't', rowId: 'a', data: {'v': 2});
    await pumpEventQueue();
    await db.deleteRow(tableId: 't', rowId: 'a');
    await pumpEventQueue();
    await subscription.cancel();
    expect(events, ['create 1', 'update 2', 'delete 2']);
  });
}
