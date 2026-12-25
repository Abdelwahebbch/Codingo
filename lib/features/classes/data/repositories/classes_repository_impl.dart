import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/features/classes/data/datasources/classes_remote_data_source.dart';
import 'package:pfe_test/features/classes/data/datasources/pending_answers_local_data_source.dart';
import 'package:pfe_test/features/classes/data/models/class_models.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/domain/repositories/classes_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

class ClassesRepositoryImpl implements ClassesRepository {
  ClassesRepositoryImpl(this._remote);

  final ClassesRemoteDataSource _remote;

  @override
  Stream<List<String>?> watchClassIds(String userId) =>
      _remote.watchClassIds(userId);

  @override
  Stream<SchoolClass?> watchClass(String classId) =>
      _remote.watchClass(classId);

  @override
  Stream<List<ClassSession>?> watchSessions(String classId) =>
      _remote.watchSessions(classId);

  @override
  Stream<List<ClassMission>?> watchMissions(String classId, String userId) =>
      _remote.watchMissions(classId, userId);

  @override
  Future<ClassPreview> previewClass(String code) => _remote.previewClass(code);

  @override
  Future<({ClassCodeStatus status, String? classId})> joinClass(
          String code, String name) =>
      _remote.joinClass(code, name);

  @override
  Future<void> leaveClass(String classId) => _remote.leaveClass(classId);

  @override
  Future<bool> isInCentre(String userId) =>
      guardFirebase(() => _remote.isInCentre(userId));

  @override
  Future<void> startMission(String missionId) =>
      _remote.startMission(missionId);

  @override
  Future<AnswerResult> sendAnswer(PendingAnswer answer) =>
      _remote.sendAnswer(answer);

  @override
  Future<List<String>> takeHints(String missionId, int number) =>
      _remote.takeHints(missionId, number);

  @override
  Future<ClassSolution> giveUp(String missionId) => _remote.giveUp(missionId);

  @override
  Future<String> askTutor(String missionId, String question, String attempt) =>
      _remote.askTutor(missionId, question, attempt);

  @override
  Future<List<ChatMessage>> getConversation(
          {required String classId,
          required String missionId,
          required String userId}) =>
      guardFirebase(() => _remote.getConversation(
          classId: classId, missionId: missionId, userId: userId));
}

class PendingAnswersRepositoryImpl implements PendingAnswersRepository {
  PendingAnswersRepositoryImpl(this._local, this._remote);

  final PendingAnswersLocalDataSource _local;
  final ClassesRemoteDataSource _remote;

  @override
  String newAttemptId() => _remote.newId();

  @override
  Future<List<PendingAnswer>> load(String userId) async =>
      (await _local.load(userId)).map(PendingAnswerModel.fromMap).toList();

  @override
  Future<void> save(String userId, PendingAnswer answer) =>
      _local.save(userId, answer.missionId, PendingAnswerModel.toMap(answer));

  @override
  Future<void> remove(String userId, String missionId) =>
      _local.remove(userId, missionId);

  @override
  Future<void> removeAll(String userId) => _local.removeAll(userId);
}
