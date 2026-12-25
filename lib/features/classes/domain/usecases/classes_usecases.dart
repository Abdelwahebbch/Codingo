import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/domain/repositories/classes_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

/// Live data of the student's classes.
class WatchClasses {
  const WatchClasses(this._classes);
  final ClassesRepository _classes;

  Stream<List<String>?> ids(String userId) => _classes.watchClassIds(userId);
  Stream<SchoolClass?> one(String classId) => _classes.watchClass(classId);
  Stream<List<ClassSession>?> sessions(String classId) =>
      _classes.watchSessions(classId);
  Stream<List<ClassMission>?> missions(String classId, String userId) =>
      _classes.watchMissions(classId, userId);
}

/// Joining and leaving.
class ManageMembership {
  const ManageMembership(this._classes);
  final ClassesRepository _classes;

  Future<ClassPreview> preview(String code) => _classes.previewClass(code);
  Future<({ClassCodeStatus status, String? classId})> join(
          String code, String name) =>
      _classes.joinClass(code, name.trim());
  Future<void> leave(String classId) => _classes.leaveClass(classId);
  Future<bool> isInCentre(String userId) => _classes.isInCentre(userId);
}

/// Help with a class mission. Each kind counts in the teacher's report.
class GetClassHelp {
  const GetClassHelp(this._classes);
  final ClassesRepository _classes;

  Future<void> start(String missionId) => _classes.startMission(missionId);
  Future<List<String>> hints(String missionId, int number) =>
      _classes.takeHints(missionId, number);
  Future<ClassSolution> giveUp(String missionId) => _classes.giveUp(missionId);
  Future<String> askTutor(String missionId, String question, String attempt) =>
      _classes.askTutor(missionId, question, attempt);
  Future<List<ChatMessage>> conversation(ClassMission mission, String userId) =>
      _classes.getConversation(
          classId: mission.classId, missionId: mission.id, userId: userId);
}

/// What became of an answer.
sealed class SendOutcome {
  const SendOutcome();
}

class AnswerGraded extends SendOutcome {
  const AnswerGraded(this.result);
  final AnswerResult result;
}

/// Still on the phone; it can be sent again.
class AnswerNotSent extends SendOutcome {
  const AnswerNotSent(this.failure);
  final Failure failure;
}

/// The server will never take it, so it is not kept.
class AnswerRefused extends SendOutcome {
  const AnswerRefused(this.failure);
  final Failure failure;
}

/// Sends answers so that none is lost and none counts twice: an answer is
/// stored before it is sent and removed only when the server has decided.
class SendClassAnswer {
  const SendClassAnswer(this._classes, this._pending);
  final ClassesRepository _classes;
  final PendingAnswersRepository _pending;

  /// After these, sending it again can never work.
  static const _final = {
    'alreadySolved',
    'missionWithdrawn',
    'notAllowed',
    'tooManyAttempts',
    'emptyAnswer',
  };

  String newAttemptId() => _pending.newAttemptId();
  Future<List<PendingAnswer>> load(String userId) => _pending.load(userId);
  Future<void> discard(String userId, String missionId) =>
      _pending.remove(userId, missionId);
  Future<void> discardAll(String userId) => _pending.removeAll(userId);

  Future<SendOutcome> call(String userId, PendingAnswer answer) async {
    await _pending.save(userId, answer);
    try {
      final result = await _classes.sendAnswer(answer);
      await _pending.remove(userId, answer.missionId);
      return AnswerGraded(result);
    } on RefusedFailure catch (failure) {
      if (!_final.contains(failure.reason)) return AnswerNotSent(failure);
      await _pending.remove(userId, answer.missionId);
      return AnswerRefused(failure);
    } on Failure catch (failure) {
      return AnswerNotSent(failure);
    }
  }
}
