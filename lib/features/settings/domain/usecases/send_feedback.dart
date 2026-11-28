import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/settings/domain/repositories/feedback_repository.dart';

class SendFeedbackParams {
  const SendFeedbackParams(
      {required this.userId, required this.username, required this.feedback});
  final String userId;
  final String username;
  final String feedback;
}

class SendFeedback implements UseCase<void, SendFeedbackParams> {
  const SendFeedback(this._repository);
  final FeedbackRepository _repository;

  @override
  Future<void> call(SendFeedbackParams p) => _repository.sendFeedback(
      userId: p.userId, username: p.username, feedback: p.feedback);
}
