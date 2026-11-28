import 'package:get_it/get_it.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/core/network/appwrite_service.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';
import 'package:pfe_test/features/auth/domain/usecases/auth_usecases.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/learning_path/data/datasources/learning_path_remote_data_source.dart';
import 'package:pfe_test/features/learning_path/data/datasources/learning_resources_local_data_source.dart';
import 'package:pfe_test/features/learning_path/data/repositories/learning_path_repository_impl.dart';
import 'package:pfe_test/features/learning_path/data/repositories/learning_resources_repository_impl.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_resources_repository.dart';
import 'package:pfe_test/features/learning_path/domain/usecases/learning_path_usecases.dart';
import 'package:pfe_test/features/missions/data/datasources/mission_remote_data_source.dart';
import 'package:pfe_test/features/missions/data/datasources/tutor_remote_data_source.dart';
import 'package:pfe_test/features/missions/data/repositories/mission_repository_impl.dart';
import 'package:pfe_test/features/missions/data/repositories/tutor_repository_impl.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/missions/domain/usecases/mission_usecases.dart';
import 'package:pfe_test/features/onboarding/data/datasources/goals_remote_data_source.dart';
import 'package:pfe_test/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:pfe_test/features/onboarding/data/repositories/goals_repository_impl.dart';
import 'package:pfe_test/features/onboarding/data/repositories/onboarding_questions_repository_impl.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/onboarding_questions_repository.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/features/party/data/datasources/party_remote_data_source.dart';
import 'package:pfe_test/features/party/data/repositories/party_repository_impl.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:pfe_test/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/settings/data/datasources/feedback_remote_data_source.dart';
import 'package:pfe_test/features/settings/data/repositories/feedback_repository_impl.dart';
import 'package:pfe_test/features/settings/domain/repositories/feedback_repository.dart';
import 'package:pfe_test/features/settings/domain/usecases/send_feedback.dart';
import 'package:pfe_test/features/settings/presentation/providers/feedback_provider.dart';

/// Service locator holding the app's object graph.
final sl = GetIt.instance;

/// Registers every data source, repository, use case and provider.
/// Call once at startup, before `runApp`.
void initDependencies() {
  _core();
  _dataSources();
  _repositories();
  _useCases();
  _providers();
}

void _core() {
  sl
    ..registerLazySingleton(AppwriteService.new)
<<<<<<< HEAD
    ..registerLazySingleton<CacheStore>(PersistentCacheStore.new)
    ..registerLazySingleton(() => CacheManager(sl()))
    ..registerLazySingleton(() => AppwriteDatabase(sl(), sl()))
=======
    ..registerLazySingleton(() => AppwriteDatabase(sl()))
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    ..registerLazySingleton(CloudFunctionsClient.new);
}

void _dataSources() {
  sl
    ..registerLazySingleton(() => AuthRemoteDataSource(sl()))
    ..registerLazySingleton(() => ProfileRemoteDataSource(sl(), sl()))
    ..registerLazySingleton(() => MissionRemoteDataSource(sl()))
    ..registerLazySingleton(() => TutorRemoteDataSource(sl()))
    ..registerLazySingleton(() => GoalsRemoteDataSource(sl()))
    ..registerLazySingleton(() => const OnboardingLocalDataSource())
    ..registerLazySingleton(() => LearningPathRemoteDataSource(sl(), sl()))
    ..registerLazySingleton(() => const LearningResourcesLocalDataSource())
    ..registerLazySingleton(() => PartyRemoteDataSource(sl(), sl()))
    ..registerLazySingleton(() => FeedbackRemoteDataSource(sl()));
}

void _repositories() {
  sl
<<<<<<< HEAD
    ..registerLazySingleton<AuthRepository>(
        () => AuthRepositoryImpl(sl(), sl()))
=======
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    ..registerLazySingleton<ProfileRepository>(
        () => ProfileRepositoryImpl(sl()))
    ..registerLazySingleton<MissionRepository>(
        () => MissionRepositoryImpl(sl()))
    ..registerLazySingleton<TutorRepository>(() => TutorRepositoryImpl(sl()))
    ..registerLazySingleton<GoalsRepository>(() => GoalsRepositoryImpl(sl()))
    ..registerLazySingleton<OnboardingQuestionsRepository>(
        () => OnboardingQuestionsRepositoryImpl(sl()))
    ..registerLazySingleton<LearningPathRepository>(
        () => LearningPathRepositoryImpl(sl()))
    ..registerLazySingleton<LearningResourcesRepository>(
        () => LearningResourcesRepositoryImpl(sl()))
    ..registerLazySingleton<PartyRepository>(() => PartyRepositoryImpl(sl()))
    ..registerLazySingleton<FeedbackRepository>(
        () => FeedbackRepositoryImpl(sl()));
}

void _useCases() {
  sl
    // auth
    ..registerLazySingleton(() => GetCurrentUser(sl()))
    ..registerLazySingleton(() => SignIn(sl()))
    ..registerLazySingleton(() => SignUp(sl()))
    ..registerLazySingleton(() => SignInWithGoogle(sl()))
    ..registerLazySingleton(() => SignOut(sl()))
    // profile
    ..registerLazySingleton(() => LoadUserSession(sl(), sl(), sl(), sl()))
    ..registerLazySingleton(() => AddPoints(sl()))
    ..registerLazySingleton(() => AddExperience(sl()))
    ..registerLazySingleton(() => UpdateSkillRating(sl(), sl()))
    ..registerLazySingleton(() => AwardBadges(sl(), sl()))
    ..registerLazySingleton(() => UpdateProfile(sl()))
    ..registerLazySingleton(() => UpdateProgrammingLanguage(sl()))
    // onboarding
    ..registerLazySingleton(() => GetOnboardingQuestions(sl()))
    ..registerLazySingleton(() => CompleteOnboarding(sl(), sl()))
    ..registerLazySingleton(() => UpdateUserGoals(sl()))
    ..registerLazySingleton(() => UpdateEducationPeriod(sl()))
    // missions
    ..registerLazySingleton(() => CheckMissionAnswer(sl()))
    ..registerLazySingleton(() => AskTutor(sl()))
    ..registerLazySingleton(() => UseAiHint(sl(), sl(), sl()))
    ..registerLazySingleton(() => AppendConversationMessage(sl()))
    ..registerLazySingleton(() => CompleteMission(sl(), sl(), sl(), sl()))
    ..registerLazySingleton(() => SurrenderMission(sl(), sl()))
    ..registerLazySingleton(() => RecordMissionFailure(sl(), sl()))
    // learning path
    ..registerLazySingleton(() => SaveLearningPath(sl()))
    ..registerLazySingleton(() => CompleteLearningPathMission(sl()))
    ..registerLazySingleton(() => GetLearningResources(sl()))
    // party
    ..registerLazySingleton(() => FindHostedParty(sl()))
    ..registerLazySingleton(() => CreateParty(sl()))
    ..registerLazySingleton(() => LeaveCurrentMembership(sl()))
    ..registerLazySingleton(() => LoadParty(sl()))
    ..registerLazySingleton(() => RemoveAllMembers(sl()))
    ..registerLazySingleton(() => LeaveParty(sl(), sl()))
    ..registerLazySingleton(() => JoinParty(sl()))
    ..registerLazySingleton(() => SetMemberReady(sl()))
    ..registerLazySingleton(() => SetPartyStarted(sl()))
    ..registerLazySingleton(() => KickMember(sl()))
    ..registerLazySingleton(() => GetPartyQuizzes(sl()))
    ..registerLazySingleton(() => RequestPartyQuizzes(sl()))
    ..registerLazySingleton(() => SubmitPartyResults(sl()))
    ..registerLazySingleton(() => ResetPartyResults(sl()))
    ..registerLazySingleton(() => GetPartyMembers(sl()))
    ..registerLazySingleton(() => SavePartyHistory(sl()))
    ..registerLazySingleton(() => GetPublicParties(sl()))
    ..registerLazySingleton(() => WatchParties(sl()))
    // settings
    ..registerLazySingleton(() => SendFeedback(sl()));
}

void _providers() {
  sl
    ..registerLazySingleton(() => AuthProvider(
          getCurrentUser: sl(),
          signIn: sl(),
          signUp: sl(),
          signInWithGoogle: sl(),
          signOut: sl(),
        ))
    ..registerLazySingleton(() => ProgressProvider(
          authProvider: sl(),
          loadUserSession: sl(),
          completeOnboarding: sl(),
          updateUserGoals: sl(),
          updateEducationPeriod: sl(),
          addPoints: sl(),
          addExperience: sl(),
          updateProfile: sl(),
          updateProgrammingLanguage: sl(),
          checkMissionAnswer: sl(),
          askTutor: sl(),
          useAiHint: sl(),
          appendConversationMessage: sl(),
          completeMission: sl(),
          surrenderMission: sl(),
          recordMissionFailure: sl(),
          saveLearningPath: sl(),
          completeLearningPathMission: sl(),
<<<<<<< HEAD
          cache: sl(),
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        ))
    ..registerLazySingleton(() => PartyProvider(
          authProvider: sl(),
          currentProgress: () => sl<ProgressProvider>().progress,
          findHostedParty: sl(),
          createParty: sl(),
          leaveCurrentMembership: sl(),
          loadParty: sl(),
          leaveParty: sl(),
          removeAllMembers: sl(),
          joinParty: sl(),
          setMemberReady: sl(),
          setPartyStarted: sl(),
          kickMember: sl(),
          getPartyQuizzes: sl(),
          requestPartyQuizzes: sl(),
          submitPartyResults: sl(),
          resetPartyResults: sl(),
          getPartyMembers: sl(),
          savePartyHistory: sl(),
          getPublicParties: sl(),
          watchParties: sl(),
        ))
    ..registerLazySingleton(
        () => FeedbackProvider(authProvider: sl(), sendFeedback: sl()));
}
