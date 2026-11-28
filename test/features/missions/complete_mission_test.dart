import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/usecases/mission_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profile;
  late FakeMissionRepository missions;
  late FakeGoalsRepository goals;
  late CompleteMission completeMission;

  setUp(() {
    profile = FakeProfileRepository();
    missions = FakeMissionRepository();
    goals = FakeGoalsRepository();
    completeMission = CompleteMission(
      missions,
      profile,
      UpdateSkillRating(profile, goals),
      AwardBadges(profile, AddPoints(profile)),
    );
  });

  test('marks the mission solved and updates count, rating and badges',
      () async {
    final user = UserProgress.empty()
      ..rate = 3
      ..totalPoints = 10
      ..badgesProgress['debug'] = 9
      ..missions = [mission(id: 'm1', type: MissionType.debug)];

    await completeMission(CompleteMissionParams(
        userId: 'u1', user: user, missionId: 'm1', rate: 1, solution: 'code'));

    expect(missions.completed, {'m1': 'code'});
    expect(user.missions.single.isCompleted, isTrue);
    expect(user.nbMissions, 1);
    expect(profile.writes['nbMission'], 1);
    expect(user.rate, greaterThan(3));
    expect(goals.savedRate, user.rate);
    // The 10th debug mission earns "Bug Hunter" and its 10 bonus points.
    expect(user.earnedBadges, ['Bug Hunter']);
    expect(user.showingBadges, ['Bug Hunter']);
    expect(user.totalPoints, 20);
    expect(profile.writes['earnedBadges'], ['Bug Hunter']);
  });

  test('a badge is only awarded once', () async {
    final user = UserProgress.empty()
      ..badgesProgress['debug'] = 20
      ..earnedBadges = ['Bug Hunter']
      ..missions = [mission(id: 'm1', type: MissionType.debug)];

    await completeMission(CompleteMissionParams(
        userId: 'u1', user: user, missionId: 'm1', rate: 1));

    expect(user.earnedBadges, ['Bug Hunter']);
    expect(user.showingBadges, isEmpty);
  });

  test('fails for a mission that is not in the daily list', () {
    expect(
      completeMission(CompleteMissionParams(
          userId: 'u1', user: UserProgress.empty(), missionId: 'x', rate: 1)),
      throwsStateError,
    );
  });
}
