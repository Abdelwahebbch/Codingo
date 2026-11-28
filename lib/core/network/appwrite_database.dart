import 'dart:async';
<<<<<<< HEAD
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
=======

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/network/appwrite_service.dart';

/// Change reported by a realtime subscription.
enum RealtimeChangeType { create, update, delete, unknown }

/// One realtime event on a table row.
class RealtimeRowEvent {
  const RealtimeRowEvent(this.type, this.payload);

  final RealtimeChangeType type;
  final Map<String, dynamic> payload;
}

/// Thin wrapper around the Appwrite TablesDB API for the app's database.
<<<<<<< HEAD
///
/// Reads given a [CachePolicy] go through the [CacheManager]; writes keep
/// those cached copies up to date. Reads without a policy (party tables,
/// anything live) always hit the network.
class AppwriteDatabase {
  AppwriteDatabase(this._appwrite, [this._cache]);

  final AppwriteService _appwrite;
  final CacheManager? _cache;

  static bool _isGone(Object error) =>
      error is AppwriteException && error.code == 404;

  Future<RowList> getRows({
    required String tableId,
    List<String>? queries,
    CachePolicy? cache,
  }) async {
    Future<RowList> fetch() => _appwrite.databases.listRows(
          databaseId: AppwriteConstants.databaseId,
          tableId: tableId,
          queries: queries,
        );
    final manager = _cache;
    if (cache == null || manager == null) return fetch();
    final map = await manager.read(
      key: CacheManager.rowsKey(tableId, jsonEncode(queries ?? const [])),
      policy: cache,
      fetch: () async => (await fetch()).toMap(),
      isOffline: isOfflineError,
    );
    return RowList.fromMap(map);
=======
class AppwriteDatabase {
  AppwriteDatabase(this._appwrite);

  final AppwriteService _appwrite;

  Future<RowList> getRows({required String tableId, List<String>? queries}) {
    return _appwrite.databases.listRows(
      databaseId: AppwriteConstants.databaseId,
      tableId: tableId,
      queries: queries,
    );
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  Future<Row> getRow({
    required String tableId,
    required String rowId,
    List<String>? queries,
<<<<<<< HEAD
    CachePolicy? cache,
  }) async {
    Future<Row> fetch() => _appwrite.databases.getRow(
          databaseId: AppwriteConstants.databaseId,
          tableId: tableId,
          rowId: rowId,
          queries: queries,
        );
    final manager = _cache;
    if (cache == null || manager == null || (queries?.isNotEmpty ?? false)) {
      return fetch();
    }
    final map = await manager.read(
      key: CacheManager.rowKey(tableId, rowId),
      policy: cache,
      fetch: () async => (await fetch()).toMap(),
      isOffline: isOfflineError,
      isGone: _isGone,
    );
    return Row.fromMap(map);
  }

  /// Forgets cached rows of [tableId], e.g. after a cloud function changed
  /// them.
  Future<void> invalidateCache(String tableId) async =>
      _cache?.invalidateTable(tableId);

=======
  }) {
    return _appwrite.databases.getRow(
      databaseId: AppwriteConstants.databaseId,
      tableId: tableId,
      rowId: rowId,
      queries: queries,
    );
  }

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  Future<Row> createRow({
    required String tableId,
    required Map<String, dynamic> data,
    String? rowId,
<<<<<<< HEAD
  }) async {
    final row = await _appwrite.databases.createRow(
=======
  }) {
    return _appwrite.databases.createRow(
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      databaseId: AppwriteConstants.databaseId,
      tableId: tableId,
      rowId: rowId ?? ID.unique(),
      data: data,
    );
<<<<<<< HEAD
    await _cache?.invalidateLists(tableId);
    return row;
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  Future<Row> updateRow({
    required String tableId,
    required String rowId,
    required Map<String, dynamic> data,
<<<<<<< HEAD
  }) async {
    final row = await _appwrite.databases.updateRow(
=======
  }) {
    return _appwrite.databases.updateRow(
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      databaseId: AppwriteConstants.databaseId,
      tableId: tableId,
      rowId: rowId,
      data: data,
    );
<<<<<<< HEAD
    await _cache?.patchRow(tableId, rowId, data);
    return row;
  }

  Future<void> deleteRow(
      {required String tableId, required String rowId}) async {
    await _appwrite.databases.deleteRow(
=======
  }

  Future<void> deleteRow({required String tableId, required String rowId}) {
    return _appwrite.databases.deleteRow(
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      databaseId: AppwriteConstants.databaseId,
      tableId: tableId,
      rowId: rowId,
    );
<<<<<<< HEAD
    await _cache?.removeRow(tableId, rowId);
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  /// Streams realtime events for rows of [tableId] (or a single [rowId]).
  /// The underlying subscription is closed when the stream is cancelled.
  Stream<RealtimeRowEvent> watchRows({
    required String tableId,
    String? rowId,
    List<String> queries = const [],
  }) {
    late RealtimeSubscription subscription;
    late StreamController<RealtimeRowEvent> controller;
    controller = StreamController<RealtimeRowEvent>(
      onListen: () {
        final table =
            Channel.tablesdb(AppwriteConstants.databaseId).table(tableId);
        subscription = _appwrite.realtime.subscribe(
          [rowId == null ? table.row() : table.row(rowId)],
          queries: queries,
        );
        subscription.stream.listen(
          (message) => controller.add(
            RealtimeRowEvent(_changeType(message.events), message.payload),
          ),
          onError: controller.addError,
        );
      },
      onCancel: () => subscription.close(),
    );
    return controller.stream;
  }

  static RealtimeChangeType _changeType(List<String> events) {
    if (events.any((e) => e.contains('create'))) {
      return RealtimeChangeType.create;
    }
    if (events.any((e) => e.contains('update'))) {
      return RealtimeChangeType.update;
    }
    if (events.any((e) => e.contains('delete'))) {
      return RealtimeChangeType.delete;
    }
    return RealtimeChangeType.unknown;
  }
}
