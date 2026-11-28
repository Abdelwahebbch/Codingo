import 'package:appwrite/appwrite.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/cache/cache_policy.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/learning_path/data/models/learning_path_models.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/missions/data/models/mission_model.dart';

class LearningPathRemoteDataSource {
  LearningPathRemoteDataSource(this._db, this._functions);

  final AppwriteDatabase _db;
  final CloudFunctionsClient _functions;

  Future<LearningPath> getLearningPath(String learningPathId) async {
<<<<<<< HEAD
    const cache = CachePolicy.userOwned;
    final lpRow = await _db.getRow(
        tableId: Tables.learningPaths, rowId: learningPathId, cache: cache);
    final byPath = [Query.equal('learningPathId', learningPathId)];
    final results = await Future.wait([
      _db.getRows(
          tableId: Tables.learningPathConcepts, queries: byPath, cache: cache),
      _db.getRows(
          tableId: Tables.learningPathMilestones,
          queries: byPath,
          cache: cache),
      _db.getRows(
        tableId: Tables.learningPathMissions,
        queries: [...byPath, Query.limit(100)],
        cache: cache,
=======
    final lpRow =
        await _db.getRow(tableId: Tables.learningPaths, rowId: learningPathId);
    final byPath = [Query.equal('learningPathId', learningPathId)];
    final results = await Future.wait([
      _db.getRows(tableId: Tables.learningPathConcepts, queries: byPath),
      _db.getRows(tableId: Tables.learningPathMilestones, queries: byPath),
      _db.getRows(
        tableId: Tables.learningPathMissions,
        queries: [...byPath, Query.limit(100)],
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      ),
    ]);

    final missions = results[2].rows.map(MissionModel.fromRow).toList();
    final concepts = results[0]
        .rows
        .map((r) => ConceptModel.fromMap(r.data, missions))
        .toList();
    final milestones = results[1]
        .rows
        .map((r) => MilestoneModel.fromMap(r.data, concepts))
        .toList();

    return LearningPath(
      id: lpRow.$id,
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

  /// Fire-and-forget request; the response body is not used.
  Future<void> requestGeneration({
    required String userId,
    required String language,
    required Map<String, dynamic> goals,
  }) async {
    await _functions.postRaw(CloudFunctionUrls.createLearningPath, {
      'progLang': language,
      'desc': goals,
      'userId': userId,
    });
<<<<<<< HEAD
    await _forgetLearningPath();
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  Future<void> requestConceptMissions({
    required String learningPathId,
    required String userId,
    required String concept,
  }) async {
    await _functions.post(CloudFunctionUrls.conceptMissions, {
      'lpID': learningPathId,
      'userId': userId,
      'desc': concept,
    });
<<<<<<< HEAD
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
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }
}
