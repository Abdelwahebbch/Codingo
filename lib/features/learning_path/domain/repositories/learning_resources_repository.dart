import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';

abstract interface class LearningResourcesRepository {
  List<LearningResource> getAllResources();
}
