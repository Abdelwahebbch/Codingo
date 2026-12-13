import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';
import 'package:pfe_test/features/party/data/models/party_models.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

class PartyRemoteDataSource {
  PartyRemoteDataSource(this._db, this._functions);

  final FirestoreDatabase _db;
  final CloudFunctionsClient _functions;

  static const _publicParties = RowQuery(equal: {'isPublic': true});

  Future<String?> findHostedPartyId(String hostId) async {
    final rows = await _db.getRows(
      tableId: Tables.party,
      query: RowQuery(equal: {'hostId': hostId}),
    );
    return rows.isEmpty ? null : rows.first.id;
  }

  Future<String> createParty(PartyPlayer host, PartySettings settings) async {
    final result = await _functions.call(CloudFunctions.createParty, {
      ..._profile(host),
      'name': settings.name,
      'maxMembers': settings.maxMembers,
      'difficulty': settings.difficulty,
      'totalRounds': settings.totalRounds,
      'isPublic': settings.isPublic,
    });
    return result['partyId'] as String;
  }

  Future<({JoinStatus status, String? partyId})> joinParty(
      String code, PartyPlayer player) async {
    final result = await _functions
        .call(CloudFunctions.joinParty, {..._profile(player), 'code': code});
    return (
      status: JoinStatus.values.byName(result['status'] as String),
      partyId: result['partyId'] as String?,
    );
  }

  static Map<String, dynamic> _profile(PartyPlayer player) =>
      {'username': player.username, 'imageId': player.imageId};

  Future<void> leaveParty() => _functions.call(CloudFunctions.leaveParty);

  Future<void> kickMember(String userId) =>
      _functions.call(CloudFunctions.kickPartyPlayer, {'playerId': userId});

  Future<Party> getParty(String partyId) async {
    final row = await _db.getRow(tableId: Tables.party, rowId: partyId);
    return PartyModel.fromRow(row);
  }

  Future<List<PartyMember>> getMembers(String partyId) async {
    final rows = await _db.getRows(
      tableId: Tables.partyMember,
      query: RowQuery(equal: {'partyId': partyId}),
    );
    return rows.map((r) => PartyMemberModel.fromMap(r.data)).toList();
  }

  Future<void> updateParty(String partyId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.party, rowId: partyId, data: data);
  }

  Future<void> updateMember(String userId, Map<String, dynamic> data) async {
    await _db.updateRow(tableId: Tables.partyMember, rowId: userId, data: data);
  }

  Future<List<PartyQuizQuestion>> getQuizzes(String partyId) async {
    final rows = await _db.getRows(
      tableId: Tables.quizzes,
      query: RowQuery(equal: {'partyId': partyId}),
    );
    return rows.map((r) => PartyQuizQuestionModel.fromMap(r.data)).toList();
  }

  /// As long as the function may take to write the questions.
  static const _startTimeout = Duration(seconds: 120);

  Future<void> startGame(String partyId) => _functions.call(
      CloudFunctions.startPartyGame, {'partyId': partyId}, _startTimeout);

  Future<int> answerQuestion(String gameId, int round, int? answer) async {
    final result = await _functions.call(CloudFunctions.answerPartyQuestion,
        {'gameId': gameId, 'round': round, 'answer': answer});
    return result['correct'] as int;
  }

  Future<GameResult> finishGame(String gameId, List<int?> answers) async {
    final result = await _functions.call(
        CloudFunctions.finishPartyGame, {'gameId': gameId, 'answers': answers});
    return (
      score: result['score'] as int,
      correctAnswers: result['correctAnswers'] as int,
      totalAnswers: result['totalAnswers'] as int,
    );
  }

  Future<void> saveHistory(Party party, List<PartyMember> ranked) async {
    await _db.createRow(
      tableId: Tables.partyHistory,
      data: {
        'hoster_id': party.hostId,
        'partyId': party.partyId,
        'partyName': party.partyName,
        'partyMembers': ranked.map(PartyMemberModel.toHistoryJson).toList(),
        'startedAt': party.startedAt?.toUtc().toIso8601String(),
        'completedAt': party.endedAt?.toUtc().toIso8601String(),
        'membersId': ranked.map((m) => m.userId).toList(),
      },
    );
  }

  Future<List<Party>> getPublicParties(String excludeHostId) async {
    final rows =
        await _db.getRows(tableId: Tables.party, query: _publicParties);
    return rows
        .map(PartyModel.fromRow)
        .where((p) => p.hostId != excludeHostId)
        .toList();
  }

  Stream<EntityChange<Party>> watchPublicParties(String excludeHostId) {
    return _db
        .watchRows(tableId: Tables.party, query: _publicParties)
        .map(_toPartyChange)
        .where((change) => change.entity.hostId != excludeHostId);
  }

  Stream<EntityChange<Party>> watchParty(String partyId) {
    return _db
        .watchRows(tableId: Tables.party, rowId: partyId)
        .map(_toPartyChange);
  }

  Stream<EntityChange<PartyMember>> watchMembers(String partyId) {
    return _db
        .watchRows(
          tableId: Tables.partyMember,
          query: RowQuery(equal: {'partyId': partyId}),
        )
        .map((e) => EntityChange(
            changeTypeOf(e.type), PartyMemberModel.fromMap(e.row.data)));
  }

  static EntityChange<Party> _toPartyChange(RealtimeRowEvent e) =>
      EntityChange(changeTypeOf(e.type), PartyModel.fromRow(e.row));
}
