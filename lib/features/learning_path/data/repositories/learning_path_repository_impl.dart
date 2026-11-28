import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
import 'package:pfe_test/features/learning_path/data/datasources/learning_path_remote_data_source.dart';
import 'package:pfe_test/features/learning_path/data/models/learning_path_models.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class LearningPathRepositoryImpl implements LearningPathRepository {
  LearningPathRepositoryImpl(this._remote);

  final LearningPathRemoteDataSource _remote;

  @override
  Future<LearningPath> getLearningPath(String userId) =>
      guardAppwrite(() => _remote.getLearningPath(userId));

  @override
  Future<void> requestGeneration({
    required String userId,
    required String language,
    required Map<String, dynamic> goals,
  }) {
    return _remote.requestGeneration(
        userId: userId, language: language, goals: goals);
  }

  @override
  Future<void> saveLearningPath(LearningPath path) {
    return guardAppwrite(() async {
      await _remote.updateRow(Tables.learningPaths, path.id, {
        'totalConceptsCompleted': path.totalConceptsCompleted,
        'overallProgressPercentage': path.overallProgressPercentage,
        'currentLevel': path.currentLevel,
        'startedAt': path.startedAt.toIso8601String(),
        'completedAt': path.completedAt?.toIso8601String(),
      });
      await Future.wait([
        for (final c in path.concepts)
          _remote.updateRow(Tables.learningPathConcepts, c.id,
              ConceptModel.progressUpdate(c)),
        for (final m in path.milestones)
          _remote.updateRow(Tables.learningPathMilestones, m.id,
              MilestoneModel.progressUpdate(m)),
        for (final ms in path.missions) _saveMission(ms),
      ]);
    });
  }

  @override
  Future<void> saveMission(Mission mission) =>
      guardAppwrite(() => _saveMission(mission));

  Future<void> _saveMission(Mission mission) {
    return _remote.updateRow(Tables.learningPathMissions, mission.id, {
      'isCompleted': mission.isCompleted,
      'Surrendered': mission.isSurrendered,
    });
  }

  @override
  Future<void> requestConceptMissions({
    required String learningPathId,
    required String userId,
    required String concept,
  }) {
    return _remote.requestConceptMissions(
        learningPathId: learningPathId, userId: userId, concept: concept);
  }
}
