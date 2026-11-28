import 'dart:convert';

import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
import 'package:pfe_test/features/onboarding/data/datasources/goals_remote_data_source.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';

class GoalsRepositoryImpl implements GoalsRepository {
  GoalsRepositoryImpl(this._remote);

  final GoalsRemoteDataSource _remote;

  @override
  Future<UserGoals> getGoals(String userId) =>
      guardAppwrite(() => _remote.getGoals(userId));

  @override
  Future<void> createGoals({
    required String userId,
    required String username,
    required Map<String, String> answers,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return guardAppwrite(() => _remote.createGoals(
          userId: userId,
          username: username,
          answers: answers,
          startDate: startDate,
          endDate: endDate,
        ));
  }

  @override
  Future<void> updateAnswers(String userId, Map<String, String> answers) =>
      guardAppwrite(
          () => _remote.update(userId, {'prompt': jsonEncode(answers)}));

  @override
  Future<void> updateEducationPeriod(
          String userId, DateTime? startDate, DateTime? endDate) =>
      guardAppwrite(() => _remote.update(userId, {
            'startDate': startDate?.toString(),
            'endDate': endDate?.toString(),
          }));

  @override
  Future<void> updateRate(String userId, double rate) =>
      guardAppwrite(() => _remote.update(userId, {'rate': rate}));
}
