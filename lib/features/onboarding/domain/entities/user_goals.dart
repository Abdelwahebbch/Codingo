/// The learner's onboarding answers and current skill rating.
class UserGoals {
  const UserGoals({required this.answers, required this.rate});

  /// Onboarding question id → chosen answer.
  final Map<String, dynamic> answers;

  /// Skill rating from 0 to 10.
  final double rate;
}
