import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// AI-backed tutoring and grading.
abstract interface class TutorRepository {
  /// Asks the AI tutor a question about [mission]; returns its answer.
  Future<String> askTutor({
    required UserProgress user,
    required Mission mission,
    required String question,
  });

  /// Has the AI grade [answer]; returns whether it is correct.
  Future<bool> reviewAnswer({
    required UserProgress user,
    required Mission mission,
    required Object? answer,
  });

  /// Asks the backend to generate custom missions.
  Future<void> requestCustomMissions();
}
