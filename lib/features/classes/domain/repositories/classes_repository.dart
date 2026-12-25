import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

/// The classes of a student. Everything about them is decided by the server;
/// the app only reads its own rows.
///
/// The lists that are watched are null while the server cannot be reached.
abstract interface class ClassesRepository {
  /// The ids of the classes the user is in now.
  Stream<List<String>?> watchClassIds(String userId);

  /// Null once the class is gone.
  Stream<SchoolClass?> watchClass(String classId);
  Stream<List<ClassSession>?> watchSessions(String classId);

  /// The user's own missions, without those the teacher took back.
  Stream<List<ClassMission>?> watchMissions(String classId, String userId);

  Future<ClassPreview> previewClass(String code);

  /// [name] is what the teacher sees.
  Future<({ClassCodeStatus status, String? classId})> joinClass(
      String code, String name);
  Future<void> leaveClass(String classId);

  /// Whether the user teaches in, or manages, a training centre.
  Future<bool> isInCentre(String userId);

  Future<void> startMission(String missionId);
  Future<AnswerResult> sendAnswer(PendingAnswer answer);

  /// The hints up to [number]. Asking for the next one counts it.
  Future<List<String>> takeHints(String missionId, int number);
  Future<ClassSolution> giveUp(String missionId);
  Future<String> askTutor(String missionId, String question, String attempt);
  Future<List<ChatMessage>> getConversation(
      {required String classId,
      required String missionId,
      required String userId});
}

/// Answers the server does not have yet, kept on the phone. They survive a
/// restart and signing out, and are only shown to the same user.
abstract interface class PendingAnswersRepository {
  String newAttemptId();
  Future<List<PendingAnswer>> load(String userId);
  Future<void> save(String userId, PendingAnswer answer);
  Future<void> remove(String userId, String missionId);

  /// For a deleted account.
  Future<void> removeAll(String userId);
}
