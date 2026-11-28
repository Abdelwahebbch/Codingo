import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profile;
  late FakeMissionRepository missions;
  late FakeGoalsRepository goals;
  late FakeLearningPathRepository paths;
  late LoadUserSession load;
  const params =
      LoadUserSessionParams(userId: 'u1', username: 'Ada', email: 'a@b.c');

  setUp(() {
    profile = FakeProfileRepository();
    missions = FakeMissionRepository();
    goals = FakeGoalsRepository();
    paths = FakeLearningPathRepository();
    load = LoadUserSession(profile, missions, goals, paths);
  });

  test('first login creates the profile and asks for onboarding', () async {
    final session = await load(params);
    expect(profile.createdInitialProfile, isTrue);
    expect(session.isFirstLogin, isTrue);
  });

  test('missing goals sends the user to onboarding', () async {
    profile.profile = UserProgress(username: 'Ada', progLanguage: 'python');
    final session = await load(params);
    expect(session.isFirstLogin, isTrue);
    expect(session.goals, isNull);
  });

<<<<<<< HEAD
  test('loads rank, missions and goals, and requests a missing path', () async {
=======
  test('loads rank, missions and goals, and requests a missing path',
      () async {
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    profile
      ..profile = UserProgress(username: 'Ada', progLanguage: 'python')
      ..rank = 4;
    missions.daily = [mission()];
    goals.goals = const UserGoals(answers: {'journey': 'explorer'}, rate: 2.5);

    final session = await load(params);

    expect(session.isFirstLogin, isFalse);
    expect(session.progress.rank, 4);
    expect(session.progress.missions, hasLength(1));
    expect(session.progress.rate, 2.5);
    expect(session.goals, {'journey': 'explorer'});
    expect(session.learningPath, isNull);
    expect(paths.generationRequests, 1);
  });
}
