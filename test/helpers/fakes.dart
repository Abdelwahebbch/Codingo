import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';

Mission mission({
  String id = 'm1',
  MissionType type = MissionType.singleChoice,
  int difficulty = 3,
  int points = 100,
  String? solution,
  List<dynamic>? correctOrder,
  bool isCompleted = false,
}) =>
    Mission(
      id: id,
      title: 'Title',
      description: 'Description',
      type: type,
      points: points,
      difficulty: difficulty,
      solution: solution,
      correctOrder: correctOrder,
      isCompleted: isCompleted,
    );

/// Records every write; reads return the configured values.
class FakeProfileRepository implements ProfileRepository {
  UserProgress? profile;
  int rank = 1;
  final writes = <String, Object?>{};
  bool createdInitialProfile = false;

  @override
  Future<UserProgress> getProfile(
      {required String userId,
      required String username,
      required String email}) async {
    if (profile == null) throw const NotFoundFailure();
    return profile!;
  }

  @override
  Future<void> createInitialProfile(
          {required String userId, required String username}) async =>
      createdInitialProfile = true;

  @override
  Future<int> getRank(int experience) async => rank;

  @override
  Future<void> updateTotalPoints(String userId, int totalPoints) async =>
      writes['totalPoints'] = totalPoints;
  @override
  Future<void> updateExperience(String userId, int experience) async =>
      writes['experience'] = experience;
  @override
  Future<void> updateTotalAIQuestions(
          String userId, int totalAIQuestions) async =>
      writes['totalAIQuestions'] = totalAIQuestions;
  @override
  Future<void> updateMissionCount(String userId, int nbMissions) async =>
      writes['nbMission'] = nbMissions;
  @override
  Future<void> updateTotalFailures(String userId, int totalFailures) async =>
      writes['totalFailures'] = totalFailures;
  @override
  Future<void> updateElo(String userId, int elo) async => writes['elo'] = elo;
  @override
  Future<void> updateBadges(String userId,
          {required Map<String, dynamic> badgesProgress,
          required List<String> earnedBadges}) async =>
      writes['earnedBadges'] = List<String>.of(earnedBadges);
  @override
<<<<<<< HEAD
  Future<void> updateProgrammingLanguage(
          String userId, String language) async =>
=======
  Future<void> updateProgrammingLanguage(String userId, String language) async =>
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      writes['progLanguage'] = language;
  @override
  Future<void> updateBio(String userId, String bio) async =>
      writes['bio'] = bio;
  @override
  Future<void> updateAvatarAndBio(String userId,
          {required String imageId, required String bio}) async =>
      writes['imageId'] = imageId;
  @override
  Future<String> uploadAvatar(String filePath) async => 'file-id';
}

class FakeMissionRepository implements MissionRepository {
  List<Mission> daily = [];
  final completed = <String, String?>{};

  @override
  Future<List<Mission>> getDailyMissions(String userId) async => daily;
  @override
  Future<void> createMissionsFromTemplates(
      {required String userId,
      required String journey,
      required String language}) async {}
  @override
  Future<void> markCompleted(String missionId,
          {required double rate, String? solution}) async =>
      completed[missionId] = solution;
  @override
  Future<void> markSurrendered(String missionId) async {}
  @override
  Future<void> updateAiPointsUsed(String missionId, int aiPointsUsed) async {}
  @override
  Future<void> updateFailures(String missionId, int nbFailed) async {}
  @override
  Future<void> updateConversation(
      String missionId, List<ChatMessage> conversation) async {}
}

class FakeGoalsRepository implements GoalsRepository {
  UserGoals? goals;
  double? savedRate;

  @override
  Future<UserGoals> getGoals(String userId) async {
    if (goals == null) throw const NotFoundFailure();
    return goals!;
  }

  @override
  Future<void> createGoals(
      {required String userId,
      required String username,
      required Map<String, String> answers,
      DateTime? startDate,
      DateTime? endDate}) async {}
  @override
  Future<void> updateAnswers(
      String userId, Map<String, String> answers) async {}
  @override
  Future<void> updateEducationPeriod(
      String userId, DateTime? startDate, DateTime? endDate) async {}
  @override
<<<<<<< HEAD
  Future<void> updateRate(String userId, double rate) async => savedRate = rate;
=======
  Future<void> updateRate(String userId, double rate) async =>
      savedRate = rate;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
}

class FakeLearningPathRepository implements LearningPathRepository {
  LearningPath? path;
  int generationRequests = 0;

  @override
  Future<LearningPath> getLearningPath(String userId) async {
    if (path == null) throw const NotFoundFailure();
    return path!;
  }

  @override
  Future<void> requestGeneration(
          {required String userId,
          required String language,
          required Map<String, dynamic> goals}) async =>
      generationRequests++;
  @override
  Future<void> saveLearningPath(LearningPath path) async {}
  @override
  Future<void> saveMission(Mission mission) async {}
  @override
  Future<void> requestConceptMissions(
      {required String learningPathId,
      required String userId,
      required String concept}) async {}
}
