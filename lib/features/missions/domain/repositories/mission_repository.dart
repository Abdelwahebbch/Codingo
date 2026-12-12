import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

abstract interface class MissionRepository {
  /// Missions created for [userId] today, or yesterday if there are none yet.
  /// Asks the AI for new ones when there are neither.
  Future<List<Mission>> getDailyMissions(String userId);

  /// Copies the mission templates that match the user's journey and language.
  Future<void> createMissionsFromTemplates({
    required String userId,
    required String journey,
    required String language,
  });

  Future<void> markCompleted(
    String missionId, {
    required double rate,
    String? solution,
  });

  Future<void> markSurrendered(String missionId);

  Future<void> updateAiPointsUsed(String missionId, int aiPointsUsed);

  Future<void> updateFailures(String missionId, int nbFailed);

  Future<void> updateConversation(
      String missionId, List<ChatMessage> conversation);
}
