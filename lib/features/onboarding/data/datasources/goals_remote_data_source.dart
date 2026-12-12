import 'dart:convert';

import 'package:pfe_test/core/cache/cache_policy.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';

class GoalsRemoteDataSource {
  GoalsRemoteDataSource(this._db);

  final FirestoreDatabase _db;

  Future<UserGoals> getGoals(String userId) async {
    final row = await _db.getRow(
        tableId: Tables.userGoals, rowId: userId, cache: CachePolicy.userOwned);
    return UserGoals(
      answers: jsonDecode(row.data['prompt']) as Map<String, dynamic>,
      rate: (row.data['rate'] as num) / 1,
    );
  }

  Future<void> createGoals({
    required String userId,
    required String username,
    required Map<String, String> answers,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await _db.createRow(
      tableId: Tables.userGoals,
      rowId: userId,
      data: {
        'username': username,
        'prompt': jsonEncode(answers),
        // The lowest skill rating, see SkillRating.
        'rate': 1.0,
        if (startDate != null && endDate != null) ...{
          'startDate': startDate.toString(),
          'endDate': endDate.toString(),
        },
      },
    );
  }

  Future<void> update(String userId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.userGoals, rowId: userId, data: data);
  }
}
