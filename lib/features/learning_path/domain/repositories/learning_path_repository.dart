import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

abstract interface class LearningPathRepository {
  /// Loads the user's learning path. Throws `NotFoundFailure` when it has
  /// not been generated yet.
  Future<LearningPath> getLearningPath(String userId);

  /// Asks the backend to generate a learning path from the user's goals.
  Future<void> requestGeneration({
    required String userId,
    required String language,
    required Map<String, dynamic> goals,
  });

  /// Persists completion state of the path, its concepts, milestones and
  /// missions.
  Future<void> saveLearningPath(LearningPath path);

  Future<void> saveMission(Mission mission);

  /// Asks the backend to generate missions for one concept.
  Future<void> requestConceptMissions({
    required String learningPathId,
    required String userId,
    required String concept,
  });
}
