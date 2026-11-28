import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// Badge names and the rules for earning them.
abstract final class BadgeRules {
  static const int pointsPerBadge = 10;

  /// Badges [user] qualifies for, in award order. Includes badges already
  /// earned; callers skip those.
  static List<String> qualifyingBadges(UserProgress user) {
    final progress = user.badgesProgress;
    int count(String type) => (progress[type] as num? ?? 0).toInt();
    final completedToday = user.missions.where((m) => m.isCompleted).length;

    return [
      if (count('debug') >= 10) 'Bug Hunter',
      if (user.nbMissionCompletedWithoutHints >= 10) 'Code Ninja',
      if (count('test') >= 20) 'Test Master',
      if (completedToday >= 5) 'Fast Learner',
      if (count('ordering') >= 10) 'Architect',
      if (count('complete') >= 10 && user.totalFailures <= 30) 'Clean Coder',
      if (count('singleChoice') >= 10 && count('multipleChoice') >= 10)
        'Team Player',
      if (user.totalAIQuestions >= 50) 'AI Whisperer',
    ];
  }
}
