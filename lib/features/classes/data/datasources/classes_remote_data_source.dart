import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';
import 'package:pfe_test/features/classes/data/models/class_models.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

/// Class rows are read live and never cached: they change while a lesson runs.
/// The queries name the fields that the security rules check.
class ClassesRemoteDataSource {
  ClassesRemoteDataSource(this._db, this._functions);

  final FirestoreDatabase _db;
  final CloudFunctionsClient _functions;

  Stream<List<T>?> _watch<T>(String tableId, Map<String, Object> equal,
          T Function(DbRow row) parse) =>
      _db
          .watchList(tableId: tableId, query: RowQuery(equal: equal))
          .map((live) => live.isLive ? live.rows.map(parse).toList() : null);

  Stream<List<String>?> watchClassIds(String userId) => _watch(
      Tables.classMembers,
      {'uid': userId, 'status': 'active'},
      (row) => row.data['classId'] as String);

  Stream<SchoolClass?> watchClass(String classId) => _db
      .watchRows(tableId: Tables.classes, rowId: classId)
      .map((event) => event.type == RealtimeChangeType.delete
          ? null
          : SchoolClassModel.fromRow(event.row));

  Stream<List<ClassSession>?> watchSessions(String classId) => _watch(
      Tables.classSessions, {'classId': classId}, ClassSessionModel.fromRow);

  Stream<List<ClassMission>?> watchMissions(String classId, String userId) =>
      _watch(
        Tables.classAssignments,
        {'classId': classId, 'uid': userId},
        ClassMissionModel.fromRow,
      ).map((all) => all?.where((m) => !m.isWithdrawn).toList());

  Future<ClassPreview> previewClass(String code) async =>
      ClassPreviewModel.fromMap(
          await _functions.call(CloudFunctions.previewClass, {'code': code}));

  Future<({ClassCodeStatus status, String? classId})> joinClass(
      String code, String name) async {
    final result = await _functions
        .call(CloudFunctions.joinClass, {'code': code, 'name': name});
    return (
      status: ClassCodeStatus.values.byName(result['status'] as String),
      classId: result['classId'] as String?,
    );
  }

  Future<void> leaveClass(String classId) =>
      _functions.call(CloudFunctions.leaveClass, {'classId': classId});

  Future<bool> isInCentre(String userId) async {
    final rows = await _db.getRows(
        tableId: Tables.centreMembers,
        query: RowQuery(equal: {'uid': userId}, limit: 1));
    return rows.isNotEmpty;
  }

  Future<void> startMission(String missionId) => _functions
      .call(CloudFunctions.startClassMission, {'missionId': missionId});

  /// Code is graded by an AI, which can take a while.
  static const _aiTimeout = Duration(seconds: 120);

  Future<AnswerResult> sendAnswer(PendingAnswer answer) async {
    final result = AnswerResultModel.fromMap(await _functions.call(
        CloudFunctions.answerClassMission,
        {
          'missionId': answer.missionId,
          'attemptId': answer.attemptId,
          'answer': answer.answer,
          'activeSeconds': answer.activeSeconds,
        },
        _aiTimeout));
    // The server added it to the profile.
    if (result.xp > 0) await _db.invalidateCache(Tables.userProfiles);
    return result;
  }

  Future<List<String>> takeHints(String missionId, int number) async {
    final result = await _functions.call(CloudFunctions.takeClassHint,
        {'missionId': missionId, 'number': number});
    return List<String>.from(result['hints'] as List);
  }

  Future<ClassSolution> giveUp(String missionId) async =>
      ClassSolutionModel.fromMap(await _functions
          .call(CloudFunctions.giveUpClassMission, {'missionId': missionId}));

  Future<String> askTutor(
      String missionId, String question, String attempt) async {
    final result = await _functions.call(
        CloudFunctions.askClassTutor,
        {'missionId': missionId, 'question': question, 'attempt': attempt},
        _aiTimeout);
    return result['response'] as String;
  }

  Future<List<ChatMessage>> getConversation(
      {required String classId,
      required String missionId,
      required String userId}) async {
    final rows = await _db.getRows(
      tableId: Tables.classConversations,
      query: RowQuery(
          equal: {'classId': classId, 'missionId': missionId, 'uid': userId}),
    );
    if (rows.isEmpty) return const [];
    return [
      for (final message in rows.first.data['messages'] as List)
        ChatMessage(
            role: (message as Map)['role'] as String,
            message: message['message'] as String),
    ];
  }

  String newId() => _db.newId();
}
