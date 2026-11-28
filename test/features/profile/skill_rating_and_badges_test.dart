import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/services/badge_rules.dart';
import 'package:pfe_test/features/profile/domain/services/skill_rating.dart';

import '../../helpers/fakes.dart';

void main() {
  group('SkillRating', () {
    test('a good result raises the rating and Elo', () {
      final r = SkillRating.update(
          currentRate: 3,
          currentElo: 100,
          missionDifficulty: 3,
          missionPoints: 0,
          score: 1);
      // expected = 0.5, k = 0.345, delta = 0.1725
      expect(r.rate, 3.17);
      expect(r.elo, 117);
    });

    test('rating stays within 1..10 and Elo never goes negative', () {
      final low = SkillRating.update(
          currentRate: 0,
          currentElo: 0,
          missionDifficulty: 5,
          missionPoints: 0,
          score: 0);
      expect(low.rate, 1);
      expect(low.elo, 0);

      final high = SkillRating.update(
          currentRate: 10,
          currentElo: 0,
          missionDifficulty: 10,
          missionPoints: 5000,
          score: 1);
      expect(high.rate, 10);
    });
  });

  group('BadgeRules', () {
    test('no badges for a new user', () {
      expect(BadgeRules.qualifyingBadges(UserProgress.empty()), isEmpty);
    });

    test('awards by mission type counts and daily completions', () {
      final user = UserProgress.empty()
        ..badgesProgress['debug'] = 10
        ..badgesProgress['singleChoice'] = 10
        ..badgesProgress['multipleChoice'] = 10
        ..missions = [
          for (var i = 0; i < 5; i++)
            mission(id: '$i', type: MissionType.debug, isCompleted: true)
        ];
      expect(BadgeRules.qualifyingBadges(user),
          ['Bug Hunter', 'Fast Learner', 'Team Player']);
    });

    test('tolerates an empty badge progress map', () {
      final user = UserProgress.empty()..badgesProgress = {};
      expect(BadgeRules.qualifyingBadges(user), isEmpty);
    });
  });
}
