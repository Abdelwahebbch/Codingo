import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._db, this._storage);

  final FirestoreDatabase _db;
  final FirebaseStorage _storage;

  Future<DbRow> getProfileRow(String userId) => _db.getRow(
      tableId: Tables.userProfiles, rowId: userId, cache: CachePolicy.fresh);

  Future<void> createProfileRow(
      String userId, Map<String, dynamic> data) async {
    await _db.createRow(
        tableId: Tables.userProfiles, rowId: userId, data: data);
  }

  Future<void> update(String userId, Map<String, dynamic> data) async {
    await _db.updateRow(
        tableId: Tables.userProfiles, rowId: userId, data: data);
  }

  Future<void> addExperience(String userId, int xp) => _db.addToField(
      tableId: Tables.userProfiles,
      rowId: userId,
      field: 'experience',
      amount: xp);

  /// Number of profiles with more than [experience] XP.
  Future<int> countProfilesAbove(int experience) => _db.countRows(
        tableId: Tables.userProfiles,
        query: RowQuery(greaterThan: {'experience': experience}),
        cache: CachePolicy.rank,
      );

  /// Uploads the user's avatar, replacing the previous one, and returns its
  /// download URL.
  Future<String> uploadAvatar(String userId, String filePath) async {
    final extension = filePath.split('.').last.toLowerCase();
    final ref = _storage.ref('avatars/$userId');
    await ref.putFile(
      File(filePath),
      SettableMetadata(
        contentType: switch (extension) {
          'png' || 'webp' || 'gif' || 'heic' => 'image/$extension',
          _ => 'image/jpeg',
        },
      ),
    );
    return ref.getDownloadURL();
  }
}
