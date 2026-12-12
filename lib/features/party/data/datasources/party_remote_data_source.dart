import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/core/network/row_query.dart';
import 'package:pfe_test/features/party/data/models/party_models.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

class PartyRemoteDataSource {
  PartyRemoteDataSource(this._db, this._functions);

  final FirestoreDatabase _db;
  final CloudFunctionsClient _functions;

  static const _publicParties = RowQuery(equal: {'isPublic': true});

  String newPartyId() => _db.newId();

  Future<String?> findHostedPartyId(String hostId) async {
    final rows = await _db.getRows(
      tableId: Tables.party,
      query: RowQuery(equal: {'hostId': hostId}),
    );
    return rows.isEmpty ? null : rows.first.id;
  }

  Future<void> createParty(Party party) async {
    await _db.createRow(
      tableId: Tables.party,
      rowId: party.partyId,
      data: PartyModel.toCreateMap(party),
    );
  }

  Future<Party> getParty(String partyId) async {
    final row = await _db.getRow(tableId: Tables.party, rowId: partyId);
    return PartyModel.fromRow(row);
  }

  Future<Party?> findPartyByCode(String code) async {
    final rows = await _db.getRows(
      tableId: Tables.party,
      query: RowQuery(equal: {'partyCode': code}),
    );
    return rows.isEmpty ? null : PartyModel.fromRow(rows.first);
  }

  Future<List<PartyMember>> getMembers(String partyId) async {
    final rows = await _db.getRows(
      tableId: Tables.partyMember,
      query: RowQuery(equal: {'partyId': partyId}),
    );
    return rows.map((r) => PartyMemberModel.fromMap(r.data)).toList();
  }

  Future<PartyMember> getMember(String userId) async {
    final row = await _db.getRow(tableId: Tables.partyMember, rowId: userId);
    return PartyMemberModel.fromMap(row.data);
  }

  Future<void> addMember(String partyId, PartyMember member,
      {required bool includeSubmitFlag}) async {
    await _db.createRow(
      tableId: Tables.partyMember,
      rowId: member.userId,
      data: PartyMemberModel.toCreateMap(partyId, member,
          includeSubmitFlag: includeSubmitFlag),
    );
  }

  Future<void> deleteMember(String userId) =>
      _db.deleteRow(tableId: Tables.partyMember, rowId: userId);

  Future<void> deleteParty(String partyId) =>
      _db.deleteRow(tableId: Tables.party, rowId: partyId);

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

  Future<void> requestQuizzes(Party party, String difficulty) async {
    await _functions.call(CloudFunctions.createPartyQuizzes, {
      'partyId': party.partyId,
      'difficulty': difficulty,
      'rounds': party.totalRounds,
    });
  }

  Future<void> saveHistory(Party party, List<PartyMember> ranked) async {
    await _db.createRow(
      tableId: Tables.partyHistory,
      data: {
        'hoster_id': party.hostId,
        'partyId': party.partyId,
        'partyName': party.partyName,
        'partyMembers': ranked.map(PartyMemberModel.toHistoryJson).toList(),
        'startedAt': party.startedAt.toString(),
        'completedAt': party.endedAt.toString(),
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
