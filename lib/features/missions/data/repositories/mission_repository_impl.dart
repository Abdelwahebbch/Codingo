import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/features/missions/data/datasources/mission_remote_data_source.dart';
import 'package:pfe_test/features/missions/data/models/mission_model.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';

class MissionRepositoryImpl implements MissionRepository {
  MissionRepositoryImpl(this._remote, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final MissionRemoteDataSource _remote;
  final DateTime Function() _clock;

  @override
  Future<List<Mission>> getDailyMissions(String userId) {
    return guardFirebase(() async {
      final today = _clock().toUtc();
      final missions = await _remote.getMissionsCreatedOn(userId, today);
      if (missions.isNotEmpty) return missions;
      final yesterday = today.subtract(const Duration(days: 1));
      final previous = await _remote.getMissionsCreatedOn(userId, yesterday);
      if (previous.isNotEmpty) return previous;

      // Missions are generated every night for active learners only: ask for
      // some when coming back after a break, or when no template matched.
      try {
        await _remote.requestDailyMissions();
      } on Failure catch (e) {
        debugPrint('MissionRepository - no daily missions: $e');
        return const [];
      }
      return _remote.getMissionsCreatedOn(userId, today);
    });
  }

  @override
  Future<void> createMissionsFromTemplates({
    required String userId,
    required String journey,
    required String language,
  }) {
    return guardFirebase(() => _remote.createMissionsFromTemplates(
        userId: userId, journey: journey, language: language));
  }

  @override
  Future<void> markCompleted(String missionId,
      {required double rate, String? solution}) {
    return guardFirebase(() => _remote.update(missionId, {
          'isCompleted': true,
          'rate': rate,
          if (solution != null) 'solution': solution,
        }));
  }

  @override
  Future<void> markSurrendered(String missionId) {
    return guardFirebase(() async {
      await _remote.update(missionId, {'Surrendered': true});
      await _remote.update(missionId, {'rate': 0.0});
    });
  }

  @override
  Future<void> updateAiPointsUsed(String missionId, int aiPointsUsed) =>
      guardFirebase(
          () => _remote.update(missionId, {'aiPointsUsed': aiPointsUsed}));

  @override
  Future<void> updateFailures(String missionId, int nbFailed) =>
      guardFirebase(() => _remote.update(missionId, {'nbFailed': nbFailed}));

  @override
  Future<void> updateConversation(
          String missionId, List<ChatMessage> conversation) =>
      guardFirebase(() => _remote.update(missionId, {
            'conversation':
                conversation.map(MissionModel.encodeMessage).toList(),
          }));
}
