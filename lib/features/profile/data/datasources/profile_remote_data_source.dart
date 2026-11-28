import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/core/network/appwrite_service.dart';

class ProfileRemoteDataSource {
  ProfileRemoteDataSource(this._db, this._appwrite);

  final AppwriteDatabase _db;
  final AppwriteService _appwrite;

  Future<Row> getProfileRow(String userId) =>
      _db.getRow(tableId: Tables.userProfiles, rowId: userId);

  Future<void> createProfileRow(String userId, Map<String, dynamic> data) async {
    await _db.createRow(tableId: Tables.userProfiles, rowId: userId, data: data);
  }

  Future<void> update(String userId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.userProfiles, rowId: userId, data: data);
  }

  /// Profile ids ordered by experience, highest first.
  Future<List<String>> getLeaderboardIds() async {
    final rows = await _db.getRows(
      tableId: Tables.userProfiles,
      queries: [Query.orderDesc('experience')],
    );
    return rows.rows.map((r) => r.$id).toList();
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
