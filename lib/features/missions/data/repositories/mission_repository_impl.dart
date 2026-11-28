import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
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
    return guardAppwrite(() async {
      final today = _clock().toUtc();
<<<<<<< HEAD
      final missions = await _remote.getMissionsCreatedOn(userId, _day(today));
=======
      final missions =
          await _remote.getMissionsCreatedOn(userId, _day(today));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      if (missions.isNotEmpty) return missions;
      final yesterday = today.subtract(const Duration(days: 1));
      return _remote.getMissionsCreatedOn(userId, _day(yesterday));
    });
  }

  static String _day(DateTime utc) => utc.toIso8601String().split('T').first;

  @override
  Future<void> createMissionsFromTemplates({
    required String userId,
    required String journey,
    required String language,
  }) {
    return guardAppwrite(() => _remote.createMissionsFromTemplates(
        userId: userId, journey: journey, language: language));
  }

  @override
  Future<void> markCompleted(String missionId,
      {required double rate, String? solution}) {
    return guardAppwrite(() => _remote.update(missionId, {
          'isCompleted': true,
          'rate': rate,
          if (solution != null) 'solution': solution,
        }));
  }

  @override
  Future<void> markSurrendered(String missionId) {
    return guardAppwrite(() async {
      await _remote.update(missionId, {'Surrendered': true});
      await _remote.update(missionId, {'rate': 0.0});
    });
  }

  @override
  Future<void> updateAiPointsUsed(String missionId, int aiPointsUsed) =>
      guardAppwrite(
          () => _remote.update(missionId, {'aiPointsUsed': aiPointsUsed}));

  @override
  Future<void> updateFailures(String missionId, int nbFailed) =>
      guardAppwrite(() => _remote.update(missionId, {'nbFailed': nbFailed}));

  @override
  Future<void> updateConversation(
          String missionId, List<ChatMessage> conversation) =>
      guardAppwrite(() => _remote.update(missionId, {
            'conversation':
                conversation.map(MissionModel.encodeMessage).toList(),
          }));
}
