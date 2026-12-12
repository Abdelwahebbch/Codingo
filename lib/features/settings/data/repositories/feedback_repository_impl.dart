import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/features/settings/data/datasources/feedback_remote_data_source.dart';
import 'package:pfe_test/features/settings/domain/repositories/feedback_repository.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl(this._remote);

  final FeedbackRemoteDataSource _remote;

  @override
  Future<void> sendFeedback({
    required String userId,
    required String username,
    required String feedback,
  }) {
    return guardFirebase(() => _remote.sendFeedback(
        userId: userId, username: username, feedback: feedback));
  }
}
