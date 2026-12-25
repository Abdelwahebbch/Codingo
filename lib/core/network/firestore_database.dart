import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/core/network/row_query.dart';

/// Change reported by a realtime subscription.
enum RealtimeChangeType { create, update, delete }

/// One realtime event on a table row.
class RealtimeRowEvent {
  const RealtimeRowEvent(this.type, this.row);

  final RealtimeChangeType type;
  final DbRow row;
}

/// All rows that match a query now. While [isLive] is false the server could
/// not be reached, and [rows] may be empty or old.
typedef LiveRows = ({List<DbRow> rows, bool isLive});

/// One document: its id and its fields, with timestamps as ISO strings.
class DbRow {
  const DbRow(this.id, this.data);

  factory DbRow.fromMap(Map<String, dynamic> map) =>
      DbRow(map[r'$id'] as String, map['data'] as Map<String, dynamic>);

  final String id;
  final Map<String, dynamic> data;

  /// The shape [CacheManager] stores.
  Map<String, dynamic> toMap() => {r'$id': id, 'data': data};
}

/// Thin wrapper around Cloud Firestore.
///
/// Reads given a [CachePolicy] go through the [CacheManager]; writes keep
/// those cached copies up to date. Reads without a policy (party tables,
/// anything live) always hit the network.
///
/// Writes run in transactions because those fail when the device is offline.
/// Plain Firestore writes would wait for a connection instead, leaving the
/// UI loading forever.
class FirestoreDatabase {
  FirestoreDatabase(this._firestore, [this._cache]);

  final FirebaseFirestore _firestore;
  final CacheManager? _cache;

  static const _serverOnly = GetOptions(source: Source.server);
  static const _writeTimeout = Duration(seconds: 15);

  /// Field set on every row when it is created.
  static const createdAt = 'createdAt';

  static bool _isGone(Object error) => error is NotFoundFailure;

  CollectionReference<Map<String, dynamic>> _table(String tableId) =>
      _firestore.collection(tableId);

  String newId() => _firestore.collection('_').doc().id;

  Future<List<DbRow>> getRows({
    required String tableId,
    RowQuery query = const RowQuery(),
    CachePolicy? cache,
  }) async {
    Future<List<DbRow>> fetch() async {
      final snapshot = await query.apply(_table(tableId)).get(_serverOnly);
      return snapshot.docs.map(_toRow).toList();
    }

    final manager = _cache;
    if (cache == null || manager == null) return fetch();
    final map = await manager.read(
      key: CacheManager.rowsKey(tableId, query.signature),
      policy: cache,
      fetch: () async {
        final rows = await fetch();
        return {
          'total': rows.length,
          'rows': rows.map((r) => r.toMap()).toList(),
        };
      },
      isOffline: isOfflineError,
    );
    return (map['rows'] as List)
        .map((r) => DbRow.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  /// Number of rows matching [query], counted by the server.
  Future<int> countRows({
    required String tableId,
    required RowQuery query,
    CachePolicy? cache,
  }) async {
    Future<int> fetch() async =>
        (await query.apply(_table(tableId)).count().get()).count ?? 0;

    final manager = _cache;
    if (cache == null || manager == null) return fetch();
    final map = await manager.read(
      key: CacheManager.rowsKey(tableId, 'count ${query.signature}'),
      policy: cache,
      fetch: () async =>
          {'total': await fetch(), 'rows': <Map<String, dynamic>>[]},
      isOffline: isOfflineError,
    );
    return map['total'] as int;
  }

  /// Throws a [NotFoundFailure] when the row does not exist.
  Future<DbRow> getRow({
    required String tableId,
    required String rowId,
    CachePolicy? cache,
  }) async {
    Future<DbRow> fetch() async {
      final snapshot = await _table(tableId).doc(rowId).get(_serverOnly);
      if (!snapshot.exists) throw NotFoundFailure('$tableId/$rowId');
      return _toRow(snapshot);
    }

    final manager = _cache;
    if (cache == null || manager == null) return fetch();
    final map = await manager.read(
      key: CacheManager.rowKey(tableId, rowId),
      policy: cache,
      fetch: () async => (await fetch()).toMap(),
      isOffline: isOfflineError,
      isGone: _isGone,
    );
    return DbRow.fromMap(map);
  }

  /// Forgets cached rows of [tableId], e.g. after a cloud function changed
  /// them.
  Future<void> invalidateCache(String tableId) async =>
      _cache?.invalidateTable(tableId);

  /// Creates a row, with a generated id unless [rowId] is given. Throws a
  /// [ConflictFailure] when [rowId] already exists.
  Future<void> createRow({
    required String tableId,
    required Map<String, dynamic> data,
    String? rowId,
  }) async {
    final doc = _table(tableId).doc(rowId);
    await _transaction((t) async {
      if (rowId != null && (await t.get(doc)).exists) {
        throw ConflictFailure('$tableId/$rowId');
      }
      t.set(doc, {...data, createdAt: FieldValue.serverTimestamp()});
    });
    await _cache?.invalidateLists(tableId);
  }

  Future<void> updateRow({
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
  }) async {
    await _transaction((t) async => t.update(_table(tableId).doc(rowId), data));
    await _cache?.patchRow(tableId, rowId, data);
  }

  /// Adds [amount] to a number that others may change at the same moment,
  /// such as a Cloud Function or the website.
  Future<void> addToField({
    required String tableId,
    required String rowId,
    required String field,
    required int amount,
  }) async {
    await _transaction((t) async => t.update(
        _table(tableId).doc(rowId), {field: FieldValue.increment(amount)}));
    await _cache?.addToRow(tableId, rowId, field, amount);
  }

  Future<void> deleteRow(
      {required String tableId, required String rowId}) async {
    await _transaction((t) async => t.delete(_table(tableId).doc(rowId)));
    await _cache?.removeRow(tableId, rowId);
  }

  Future<void> _transaction(Future<void> Function(Transaction t) body) =>
      _firestore.runTransaction(body, timeout: _writeTimeout);

  /// Streams changes to rows of [tableId] matching [query], or to the single
  /// row [rowId]. Rows that already match are reported first, as `create`.
  /// A row that stops matching is reported as `delete`.
  Stream<RealtimeRowEvent> watchRows({
    required String tableId,
    String? rowId,
    RowQuery query = const RowQuery(),
  }) {
    if (rowId != null) return _watchRow(tableId, rowId);
    return query
        .apply(_table(tableId))
        .snapshots()
        .expand((snapshot) => snapshot.docChanges.map((c) => RealtimeRowEvent(
            switch (c.type) {
              DocumentChangeType.added => RealtimeChangeType.create,
              DocumentChangeType.modified => RealtimeChangeType.update,
              DocumentChangeType.removed => RealtimeChangeType.delete,
            },
            _toRow(c.doc))));
  }

  /// Streams the whole list of rows matching [query] after every change.
  Stream<LiveRows> watchList({
    required String tableId,
    required RowQuery query,
  }) {
    return query
        .apply(_table(tableId))
        // Otherwise an empty list seen offline would never be confirmed.
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => (
              rows: snapshot.docs.map(_toRow).toList(),
              isLive: !snapshot.metadata.isFromCache,
            ));
  }

  /// Reads the row directly instead of through a query, because security
  /// rules can allow reading one row without allowing to search for it.
  Stream<RealtimeRowEvent> _watchRow(String tableId, String rowId) {
    DbRow? last;
    return _table(tableId).doc(rowId).snapshots().expand((doc) {
      final previous = last;
      final row = last = doc.exists ? _toRow(doc) : null;
      return [
        if (row != null)
          RealtimeRowEvent(
              previous == null
                  ? RealtimeChangeType.create
                  : RealtimeChangeType.update,
              row)
        else if (previous != null)
          RealtimeRowEvent(RealtimeChangeType.delete, previous),
      ];
    });
  }

  static DbRow _toRow(DocumentSnapshot<Map<String, dynamic>> doc) =>
      DbRow(doc.id, {
        for (final MapEntry(:key, :value) in doc.data()!.entries)
          key: value is Timestamp
              ? value.toDate().toUtc().toIso8601String()
              : value,
      });
}
