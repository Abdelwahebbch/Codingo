import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';

abstract interface class GoalsRepository {
  /// Throws `NotFoundFailure` when onboarding was never completed.
  Future<UserGoals> getGoals(String userId);

  Future<void> createGoals({
    required String userId,
    required String username,
    required Map<String, String> answers,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<void> updateAnswers(String userId, Map<String, String> answers);

  Future<void> updateEducationPeriod(
      String userId, DateTime? startDate, DateTime? endDate);

  Future<void> updateRate(String userId, double rate);
}
