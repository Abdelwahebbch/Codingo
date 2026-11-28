import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';

class FeedbackRemoteDataSource {
  FeedbackRemoteDataSource(this._db);

  final AppwriteDatabase _db;

  Future<void> sendFeedback({
    required String userId,
    required String username,
    required String feedback,
  }) async {
    await _db.createRow(
      tableId: Tables.feedbacks,
      data: {'feedback': feedback, 'username': username, 'userid': userId},
    );
  }
}
