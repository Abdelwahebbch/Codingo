import 'package:flutter/foundation.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/settings/domain/usecases/send_feedback.dart';

class FeedbackProvider extends ChangeNotifier {
  FeedbackProvider(
      {required AuthProvider authProvider, required SendFeedback sendFeedback})
      : _authProvider = authProvider,
        _sendFeedback = sendFeedback;

  final AuthProvider _authProvider;
  final SendFeedback _sendFeedback;

  Future<void> send(String feedback) {
    final user = _authProvider.currentUser!;
    return _sendFeedback(SendFeedbackParams(
        userId: user.id, username: user.name, feedback: feedback));
  }
}
