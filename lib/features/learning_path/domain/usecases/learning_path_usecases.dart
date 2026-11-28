import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_resources_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class SaveLearningPath implements UseCase<void, LearningPath> {
  const SaveLearningPath(this._repository);
  final LearningPathRepository _repository;

  @override
  Future<void> call(LearningPath path) => _repository.saveLearningPath(path);
}

/// Marks a learning-path mission as solved and saves it.
class CompleteLearningPathMission implements UseCase<void, Mission> {
  const CompleteLearningPathMission(this._repository);
  final LearningPathRepository _repository;

  @override
  Future<void> call(Mission mission) {
    mission.isCompleted = true;
    return _repository.saveMission(mission);
  }
}

/// Synchronous: the resources ship with the app.
class GetLearningResources {
  const GetLearningResources(this._repository);
  final LearningResourcesRepository _repository;

  List<LearningResource> call() => _repository.getAllResources();
}
