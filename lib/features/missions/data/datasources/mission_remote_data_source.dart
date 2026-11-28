import 'package:appwrite/appwrite.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/cache/cache_policy.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/features/missions/data/models/mission_model.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class MissionRemoteDataSource {
  MissionRemoteDataSource(this._db);

  final AppwriteDatabase _db;

  /// Missions of [userId] created on the UTC day [day] (yyyy-MM-dd).
  Future<List<Mission>> getMissionsCreatedOn(String userId, String day) async {
    final response = await _db.getRows(
      tableId: Tables.missions,
      queries: [
        Query.equal('user_id', userId),
        Query.createdAfter('${day}T00:00:00Z'),
        Query.createdBefore('${day}T23:59:59Z'),
        Query.orderDesc('\$createdAt'),
      ],
<<<<<<< HEAD
      cache: CachePolicy.fresh,
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    );
    return response.rows.map(MissionModel.fromRow).toList();
  }

  Future<void> createMissionsFromTemplates({
    required String userId,
    required String journey,
    required String language,
  }) async {
    final templates = await _db.getRows(
      tableId: Tables.missionTemplates,
      queries: [
        Query.equal('user_category', journey),
        Query.equal('language', language),
      ],
<<<<<<< HEAD
      cache: CachePolicy.reference,
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    );
    for (final row in templates.rows) {
      await _db.createRow(
        tableId: Tables.missions,
        data: {
          'user_id': userId,
          'title': row.data['title'],
          'type': row.data['type'],
          'difficulty': row.data['difficulty'],
          'initialCode': row.data['initialCode'],
          'solution': row.data['solution'],
          'options': List<String>.from(row.data['options']),
          'correctOrder': List<String>.from(row.data['correctOrder']),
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

  Future<void> update(String missionId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.missions, rowId: missionId, data: data);
  }
}
