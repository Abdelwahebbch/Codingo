import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/services/mission_scoring.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

import '../../helpers/fakes.dart';

void main() {
  group('needsAiReview', () {
    test('code missions and tests without a solution go to the AI', () {
      expect(mission(type: MissionType.debug).needsAiReview, isTrue);
      expect(mission(type: MissionType.complete).needsAiReview, isTrue);
      expect(mission(type: MissionType.test).needsAiReview, isTrue);
      expect(mission(type: MissionType.test, solution: '42').needsAiReview,
          isFalse);
      expect(mission(type: MissionType.ordering).needsAiReview, isFalse);
    });
  });

  group('isCorrectLocally', () {
    test('single choice matches the stored solution', () {
      final m = mission(type: MissionType.singleChoice, solution: 'B');
      expect(MissionScoring.isCorrectLocally(m, 'B'), isTrue);
      expect(MissionScoring.isCorrectLocally(m, 'C'), isFalse);
    });

    test('multiple choice ignores order but needs every answer', () {
      final m = mission(type: MissionType.multipleChoice, solution: 'A,C');
      expect(MissionScoring.isCorrectLocally(m, ['C', 'A']), isTrue);
      expect(MissionScoring.isCorrectLocally(m, ['A']), isFalse);
      expect(MissionScoring.isCorrectLocally(m, 'A,C'), isFalse);
    });

    test('ordering needs the exact order', () {
      final m = mission(type: MissionType.ordering, correctOrder: ['a', 'b']);
      expect(MissionScoring.isCorrectLocally(m, ['a', 'b']), isTrue);
      expect(MissionScoring.isCorrectLocally(m, ['b', 'a']), isFalse);
    });

    test('test missions compare against the solution without newlines', () {
      final m = mission(type: MissionType.test, solution: '1\n2');
      expect(MissionScoring.isCorrectLocally(m, 'out: 1 2'), isTrue);
    });

    test('code missions cannot be graded locally', () {
      expect(
          () => MissionScoring.isCorrectLocally(
              mission(type: MissionType.debug), 'code'),
          throwsArgumentError);
    });
  });

  group('performanceRate', () {
    test('is 1 for a clean solve and penalises hints and failures', () {
      final user = UserProgress.empty()
        ..totalPoints = 9
        ..totalFailures = 9;
      expect(MissionScoring.performanceRate(mission(), user), 1);

      final m = mission()
        ..aiPointsUsed = 5
        ..nbFailed = 5;
      expect(MissionScoring.performanceRate(m, user), closeTo(0.85, 1e-9));
    });

    test('never goes below 0', () {
      final m = mission()..aiPointsUsed = 1000;
      expect(MissionScoring.performanceRate(m, UserProgress.empty()), 0);
    });
  });
}
