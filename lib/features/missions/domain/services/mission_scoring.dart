import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// Pure rules for grading missions.
abstract final class MissionScoring {
  /// Checks an answer locally against the mission's stored solution.
  /// Only valid for missions where [Mission.needsAiReview] is false.
  static bool isCorrectLocally(Mission mission, Object? answer) {
    switch (mission.type) {
      case MissionType.singleChoice:
        return answer.toString().contains(mission.solution.toString());
      case MissionType.multipleChoice:
        if (answer is! List<String>) return false;
        final correctAnswers = mission.solution?.split(',') ?? [];
        return answer.length == correctAnswers.length &&
            answer.every(correctAnswers.contains);
      case MissionType.ordering:
        if (answer is! List<String>) return false;
        final correctOrder = mission.correctOrder ?? [];
        return _sameOrder(answer, correctOrder);
      case MissionType.test:
        return answer
            .toString()
            .contains(mission.solution.toString().replaceAll('\n', ' '));
      case MissionType.debug:
      case MissionType.complete:
        throw ArgumentError('${mission.type} missions need an AI review');
    }
  }

  /// Performance rate (0–1) for a solved mission: penalises AI hints and
  /// failed attempts relative to the user's totals.
  static double performanceRate(Mission mission, UserProgress user) {
    final rate = 1 -
        ((mission.aiPointsUsed / (user.totalPoints + 1)) * 0.2 +
            (mission.nbFailed / (user.totalFailures + 1)) * 0.1);
    return rate < 0.0 ? 0.0 : rate;
  }

  static bool _sameOrder(List l1, List l2) {
    if (l1.length != l2.length) return false;
    for (var i = 0; i < l1.length; i++) {
      if (l1[i] != l2[i]) return false;
    }
    return true;
  }
}
