import 'package:pfe_test/features/learning_path/data/datasources/learning_resources_local_data_source.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_resources_repository.dart';

class LearningResourcesRepositoryImpl implements LearningResourcesRepository {
  const LearningResourcesRepositoryImpl(this._local);

  final LearningResourcesLocalDataSource _local;

  @override
  List<LearningResource> getAllResources() => _local.getAllSampleResources();
}
