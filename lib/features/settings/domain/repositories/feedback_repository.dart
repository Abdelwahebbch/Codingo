abstract interface class FeedbackRepository {
  Future<void> sendFeedback({
    required String userId,
    required String username,
    required String feedback,
  });
}
