import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';
import 'package:pfe_test/features/learning_path/data/models/learning_path_models.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/missions/data/models/mission_model.dart';

class LearningPathRemoteDataSource {
  LearningPathRemoteDataSource(this._db, this._functions);

  final FirestoreDatabase _db;
  final CloudFunctionsClient _functions;

  Future<LearningPath> getLearningPath(String learningPathId) async {
    const cache = CachePolicy.userOwned;
    final lpRow = await _db.getRow(
        tableId: Tables.learningPaths, rowId: learningPathId, cache: cache);
    final byPath = RowQuery(equal: {'learningPathId': learningPathId});
    final results = await Future.wait([
      _db.getRows(
          tableId: Tables.learningPathConcepts, query: byPath, cache: cache),
      _db.getRows(
          tableId: Tables.learningPathMilestones, query: byPath, cache: cache),
      _db.getRows(
        tableId: Tables.learningPathMissions,
        query: byPath,
        cache: cache,
      ),
    ]);

    final missions = results[2].map(MissionModel.fromRow).toList();
    final concepts =
        results[0].map((r) => ConceptModel.fromRow(r, missions)).toList();
    final milestones =
        results[1].map((r) => MilestoneModel.fromRow(r, concepts)).toList();

    return LearningPath(
      id: lpRow.id,
      language: lpRow.data['language'],
      milestones: milestones,
      concepts: concepts,
      missions: missions,
      startedAt: DateTime.now(),
      completedAt: DateTime.now(),
      currentLevel: lpRow.data['currentLevel'],
    );
  }

  Future<void> updateRow(
      String tableId, String rowId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: tableId, rowId: rowId, data: data);
  }

  /// Generating a path takes the AI a minute or more.
  static const _generationTimeout = Duration(minutes: 5);

  Future<void> requestGeneration({
    required String language,
    required Map<String, dynamic> goals,
  }) async {
    await _functions.call(CloudFunctions.createLearningPath,
        {'language': language, 'goals': goals}, _generationTimeout);
    await _forgetLearningPath();
  }

  Future<void> requestConceptMissions(String conceptId) async {
    await _functions.call(CloudFunctions.createConceptMissions,
        {'conceptId': conceptId}, _generationTimeout);
    await _forgetLearningPath();
  }

  /// The cloud functions above write learning path rows directly.
  Future<void> _forgetLearningPath() async {
    for (final table in const [
      Tables.learningPaths,
      Tables.learningPathConcepts,
      Tables.learningPathMilestones,
      Tables.learningPathMissions,
    ]) {
      await _db.invalidateCache(table);
    }
  }
}
