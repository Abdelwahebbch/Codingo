import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/splash/presentation/screens/splash_screen.dart';
import 'package:pfe_test/main.dart';

import '../helpers/fakes.dart';
import '../helpers/ui_harness.dart';

/// Time one request to the server takes.
const _latency = Duration(milliseconds: 200);

Future<T> _slow<T>(Future<T> Function() body, [int requests = 1]) =>
    Future.delayed(_latency * requests, body);

class _SlowAuth implements AuthRepository {
  int signOuts = 0;

  @override
  Future<AppUser?> getCurrentUser() => _slow(() async =>
      const AppUser(id: 'u1', name: 'Ada Lovelace', email: 'ada@example.com'));

  @override
  Future<void> signOut() => _slow(() async => signOuts++);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SlowProfile extends FakeProfileRepository {
  int loads = 0;

  @override
  Future<UserProgress> getProfile(
      {required String userId,
      required String username,
      required String email}) {
    loads++;
    return _slow(() =>
        super.getProfile(userId: userId, username: username, email: email));
  }

  @override
  Future<int> getRank(int experience) => _slow(() => super.getRank(experience));
}

class _SlowMissions extends FakeMissionRepository {
  @override
  Future<List<Mission>> getDailyMissions(String userId) =>
      _slow(() => super.getDailyMissions(userId));
}

class _SlowGoals extends FakeGoalsRepository {
  @override
  Future<UserGoals> getGoals(String userId) =>
      _slow(() => super.getGoals(userId));
}

class _SlowPaths extends FakeLearningPathRepository {
  // The path row, then its concepts, milestones and missions together.
  @override
  Future<LearningPath> getLearningPath(String userId) =>
      _slow(() => super.getLearningPath(userId), 2);
}

void main() {
  setUpAll(registerLocalUseCases);

  late _SlowAuth repo;
  late _SlowProfile profile;
  late AuthProvider auth;
  late ProgressProvider progress;

  setUp(() {
    repo = _SlowAuth();
    profile = _SlowProfile();
    final sl = GetIt.instance;
    sl.registerLazySingleton(() => auth = authProviderOver(repo));
    sl.registerLazySingleton(() => progress = progressProviderOver(
          sl<AuthProvider>(),
          profile: profile
            ..profile =
                UserProgress(username: 'Ada Lovelace', progLanguage: 'python'),
          missions: _SlowMissions()..daily = [mission()],
          goals: _SlowGoals()
            ..goals =
                const UserGoals(answers: {'journey': 'explorer'}, rate: 2.5),
          paths: _SlowPaths(),
        ));
    sl.registerLazySingleton(() => testClassesProvider(sl<AuthProvider>()));
  });

  tearDown(() {
    GetIt.instance
      ..unregister<ClassesProvider>()
      ..unregister<AuthProvider>()
      ..unregister<ProgressProvider>();
  });

  testWidgets('the session loads while the splash animation plays',
      (tester) async {
    await tester.pumpWidget(const CodingoApp());

    var elapsed = Duration.zero;
    const frame = Duration(milliseconds: 16);
    while (find.byType(DashboardScreen).evaluate().isEmpty) {
      expect(elapsed, lessThan(const Duration(seconds: 10)));
      await tester.pump(frame);
      elapsed += frame;
    }

    debugPrint('Dashboard after ${elapsed.inMilliseconds} ms');
    expect(
        elapsed,
        lessThan(AnimatedCodingoSplashScreen.introDuration +
            const Duration(milliseconds: 100)),
        reason: 'the app must not start loading after the animation');

    await settle(tester);
    expect(find.text("Today's missions"), findsOneWidget);
    expect(find.text('0 / 1 done'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signing out does not load the session again', (tester) async {
    await tester.pumpWidget(const CodingoApp());
    await settle(tester, seconds: 4);
    expect(profile.loads, 1);

    final signOut = auth.signOut();
    await settle(tester);
    await signOut;

    expect(repo.signOuts, 1);
    expect(profile.loads, 1);
    expect(progress.status, AuthStatus.unauthenticated);
    expect(progress.progress.missions, isEmpty);
  });
}
