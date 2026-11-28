import 'package:appwrite/appwrite.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/party/data/models/party_models.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

class PartyRemoteDataSource {
  PartyRemoteDataSource(this._db, this._functions);

  final AppwriteDatabase _db;
  final CloudFunctionsClient _functions;

  List<String> _publicPartyQueries(String excludeHostId) => [
        Query.equal('isPublic', true),
        Query.notEqual('hostId', excludeHostId),
      ];

  Future<String?> findHostedPartyId(String hostId) async {
    final result = await _db.getRows(
      tableId: Tables.party,
      queries: [Query.equal('hostId', hostId)],
    );
    return result.rows.isEmpty ? null : result.rows.first.$id;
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
    return PartyModel.fromMap(row.data, id: row.$id);
  }

  Future<Party?> findPartyByCode(String code) async {
    final result = await _db.getRows(
      tableId: Tables.party,
      queries: [Query.equal('partyCode', code)],
    );
    if (result.rows.isEmpty) return null;
    final row = result.rows.first;
    return PartyModel.fromMap(row.data, id: row.$id);
  }

  Future<List<PartyMember>> getMembers(String partyId) async {
    final result = await _db.getRows(
      tableId: Tables.partyMember,
      queries: [Query.equal('partyId', partyId)],
    );
    return result.rows.map((r) => PartyMemberModel.fromMap(r.data)).toList();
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
    final result = await _db.getRows(
      tableId: Tables.quizzes,
      queries: [
        Query.equal('partyId', partyId),
        Query.orderDesc('\$createdAt'),
      ],
    );
    return result.rows
        .map((r) => PartyQuizQuestionModel.fromMap(r.data))
        .toList();
  }

  Future<void> requestQuizzes(Party party, String difficulty) async {
    await _functions.post(CloudFunctionUrls.partyQuizzes, {
      'difficulty': difficulty,
      'party_id': party.partyId,
      'nb_rounds': party.totalRounds,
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
    final result = await _db.getRows(
      tableId: Tables.party,
      queries: _publicPartyQueries(excludeHostId),
    );
    return result.rows
        .map((r) => PartyModel.fromMap(r.data, id: r.$id))
        .toList();
  }

  Stream<EntityChange<Party>> watchPublicParties(String excludeHostId) {
    return _db
        .watchRows(
          tableId: Tables.party,
          queries: _publicPartyQueries(excludeHostId),
        )
        .map(_toPartyChange);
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
          queries: [Query.equal('partyId', partyId)],
        )
        .map((e) => EntityChange(
            changeTypeOf(e.type), PartyMemberModel.fromMap(e.payload)));
  }

  static EntityChange<Party> _toPartyChange(RealtimeRowEvent e) =>
      EntityChange(changeTypeOf(e.type),
          PartyModel.fromMap(e.payload, id: e.payload[r'$id']));
}
