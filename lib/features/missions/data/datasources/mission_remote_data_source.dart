import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';
import 'package:pfe_test/features/missions/data/models/mission_model.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class MissionRemoteDataSource {
  MissionRemoteDataSource(this._db, this._functions);

  final FirestoreDatabase _db;
  final CloudFunctionsClient _functions;

  /// Missions of [userId] created on the UTC day of [date].
  Future<List<Mission>> getMissionsCreatedOn(
      String userId, DateTime date) async {
    final start = DateTime.utc(date.year, date.month, date.day);
    final rows = await _db.getRows(
      tableId: Tables.missions,
      query: RowQuery(
        equal: {'user_id': userId},
        atLeast: {FirestoreDatabase.createdAt: start},
        lessThan: {
          FirestoreDatabase.createdAt: start.add(const Duration(days: 1))
        },
        newestFirst: true,
      ),
      cache: CachePolicy.fresh,
    );
    return rows.map(MissionModel.fromRow).toList();
  }

  Future<void> createMissionsFromTemplates({
    required String userId,
    required String journey,
    required String language,
  }) async {
    final templates = await _db.getRows(
      tableId: Tables.missionTemplates,
      query: RowQuery(equal: {'user_category': journey, 'language': language}),
      cache: CachePolicy.reference,
    );
    for (final row in templates) {
      await _db.createRow(
        tableId: Tables.missions,
        data: {
          'user_id': userId,
          'title': row.data['title'],
          'type': row.data['type'],
          'difficulty': row.data['difficulty'],
          'initialCode': row.data['initialCode'],
          'solution': row.data['solution'],
          'options': List<String>.from(row.data['options'] ?? const []),
          'correctOrder':
              List<String>.from(row.data['correctOrder'] ?? const []),
          'points': row.data['points'],
          'isCompleted': false,
          'description': row.data['description'],
          'nbFailed': 0,
          'aiPointsUsed': 0,
          'conversation': [],
          'rate': 0,
        },
      );
    }
  }

  /// Has the AI create today's missions for the signed-in user, unless they
  /// exist already.
  Future<void> requestDailyMissions() async {
    await _functions.call(CloudFunctions.createDailyMissions);
  }

  Future<void> update(String missionId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.missions, rowId: missionId, data: data);
  }
}
