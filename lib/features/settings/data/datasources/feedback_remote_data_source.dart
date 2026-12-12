import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/firestore_database.dart';

class FeedbackRemoteDataSource {
  FeedbackRemoteDataSource(this._db);

  final FirestoreDatabase _db;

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
