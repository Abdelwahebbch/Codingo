import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/core/network/appwrite_service.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._db, this._appwrite);

  final AppwriteDatabase _db;
  final AppwriteService _appwrite;

  Future<Row> getProfileRow(String userId) => _db.getRow(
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

  /// Number of profiles with more than [experience] XP.
  Future<int> countProfilesAbove(int experience) async {
    final rows = await _db.getRows(
      tableId: Tables.userProfiles,
      queries: [
        Query.greaterThan('experience', experience),
        Query.limit(1),
      ],
      cache: CachePolicy.rank,
    );
    return rows.total;
  }

  Future<String> uploadAvatar(String filePath) async {
    final file = await _appwrite.storage.createFile(
      bucketId: AppwriteConstants.avatarsBucketId,
      fileId: ID.unique(),
      file: InputFile.fromPath(
        path: filePath,
        filename: filePath.split('/').last,
      ),
    );
    return file.$id;
  }
}
