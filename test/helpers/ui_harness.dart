import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pfe_test/core/ads/ad_service.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/learning_path/data/datasources/learning_resources_local_data_source.dart';
import 'package:pfe_test/features/learning_path/data/repositories/learning_resources_repository_impl.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/usecases/learning_path_usecases.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/missions/domain/usecases/mission_usecases.dart';
import 'package:pfe_test/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:pfe_test/features/onboarding/data/repositories/onboarding_questions_repository_impl.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';

import 'fakes.dart';

/// Registers what screens read from the service locator: the local-only use
/// cases, and an ad service that never starts, so no ads load.
void registerLocalUseCases() {
  final sl = GetIt.instance;
  if (!sl.isRegistered<AdService>()) {
    sl.registerLazySingleton(AdService.new);
  }
  if (!sl.isRegistered<GetOnboardingQuestions>()) {
    sl.registerLazySingleton(() => const GetOnboardingQuestions(
        OnboardingQuestionsRepositoryImpl(OnboardingLocalDataSource())));
  }
  if (!sl.isRegistered<GetLearningResources>()) {
    sl.registerLazySingleton(() => const GetLearningResources(
        LearningResourcesRepositoryImpl(LearningResourcesLocalDataSource())));
  }
}

class FakeTutor implements TutorRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [ProgressProvider] over in-memory fakes, signed out (so it never
/// loads), with [progress] filled in by hand.
ProgressProvider testProgressProvider(AuthProvider auth,
    {UserGoals? goals, LearningPath? path}) {
  final profile = FakeProfileRepository();
  final missions = FakeMissionRepository();
  final goalsRepo = FakeGoalsRepository()..goals = goals;
  final paths = FakeLearningPathRepository()..path = path;
  final tutor = FakeTutor();
  final addPoints = AddPoints(profile);
  final rating = UpdateSkillRating(profile, goalsRepo);
  final provider = ProgressProvider(
    authProvider: auth,
    loadUserSession: LoadUserSession(profile, missions, goalsRepo, paths),
    completeOnboarding: CompleteOnboarding(goalsRepo, missions),
    updateUserGoals: UpdateUserGoals(goalsRepo),
    updateEducationPeriod: UpdateEducationPeriod(goalsRepo),
    addPoints: addPoints,
    addExperience: AddExperience(profile),
    updateProfile: UpdateProfile(profile),
    updateProgrammingLanguage: UpdateProgrammingLanguage(profile),
    checkMissionAnswer: CheckMissionAnswer(tutor),
    askTutor: AskTutor(tutor),
    useAiHint: UseAiHint(missions, profile, addPoints),
    appendConversationMessage: AppendConversationMessage(missions),
    completeMission: CompleteMission(
        missions, profile, rating, AwardBadges(profile, addPoints)),
    surrenderMission: SurrenderMission(missions, rating),
    recordMissionFailure: RecordMissionFailure(missions, profile),
    saveLearningPath: SaveLearningPath(paths),
    completeLearningPathMission: CompleteLearningPathMission(paths),
  );
  final seeded = UserProgress(username: '', progLanguage: '');
  profile
    ..profile = seeded
    ..rank = 12;
  seeded
    ..username = 'Ada Lovelace'
    ..progLanguage = 'python'
    ..experience = 3200
    ..totalPoints = 1240
    ..rank = 12
    ..elo = 1350
    ..nbMissions = 18
    ..bio = 'Loves recursion'
    ..earnedBadges = ['Bug Hunter', 'Code Ninja']
    ..badgesProgress = {
      'debug': 10,
      'complete': 4,
      'multipleChoice': 3,
      'ordering': 2,
      'singleChoice': 7,
      'test': 5,
    };
  missions.daily = [
    mission(id: 'a', type: MissionType.debug),
    mission(id: 'b', type: MissionType.ordering, isCompleted: true),
    mission(id: 'c', type: MissionType.multipleChoice)..isSurrendered = true,
  ];
  return provider;
}

/// Advances time frame by frame so animations can start and finish.
Future<void> settle(WidgetTester tester, {int seconds = 2}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
