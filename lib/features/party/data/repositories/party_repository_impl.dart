import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/features/party/data/datasources/party_remote_data_source.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

class PartyRepositoryImpl implements PartyRepository {
  PartyRepositoryImpl(this._remote);

  final PartyRemoteDataSource _remote;

  @override
  String newPartyId() => _remote.newPartyId();

  @override
  Future<String?> findHostedPartyId(String hostId) =>
      guardFirebase(() => _remote.findHostedPartyId(hostId));

  @override
  Future<void> createParty(Party party) =>
      guardFirebase(() => _remote.createParty(party));

  @override
  Future<Party> getParty(String partyId) =>
      guardFirebase(() => _remote.getParty(partyId));

  @override
  Future<Party?> findPartyByCode(String code) =>
      guardFirebase(() => _remote.findPartyByCode(code));

  @override
  Future<List<PartyMember>> getMembers(String partyId) =>
      guardFirebase(() => _remote.getMembers(partyId));

  @override
  Future<PartyMember> getMember(String userId) =>
      guardFirebase(() => _remote.getMember(userId));

  @override
  Future<void> addMember(String partyId, PartyMember member,
          {bool includeSubmitFlag = true}) =>
      guardFirebase(() => _remote.addMember(partyId, member,
          includeSubmitFlag: includeSubmitFlag));

  @override
  Future<void> removeMember(String userId) =>
      guardFirebase(() => _remote.deleteMember(userId));

  @override
  Future<void> deleteParty(String partyId) =>
      guardFirebase(() => _remote.deleteParty(partyId));

  @override
  Future<void> setStarted(String partyId, bool isStarted) => guardFirebase(
      () => _remote.updateParty(partyId, {'isStarted': isStarted}));

  @override
  Future<void> setMemberReady(String userId, bool isReady) =>
      guardFirebase(() => _remote.updateMember(userId, {'isReady': isReady}));

  @override
  Future<void> submitResults(PartyMember member) =>
      guardFirebase(() => _remote.updateMember(member.userId, {
            'correctAnswers': member.correctAnswers,
            'score': member.score,
            'totalAnswers': member.totalAnswers,
            'isSubmit': true,
          }));

  @override
  Future<void> resetResults(String userId) =>
      guardFirebase(() => _remote.updateMember(userId, {
            'score': 0,
            'correctAnswers': 0,
            'totalAnswers': 0,
            'isSubmit': false,
          }));

  @override
  Future<List<PartyQuizQuestion>> getQuizzes(String partyId) =>
      guardFirebase(() => _remote.getQuizzes(partyId));

  @override
  Future<void> requestQuizzes(Party party, String difficulty) =>
      _remote.requestQuizzes(party, difficulty);

  @override
  Future<void> saveHistory(Party party, List<PartyMember> rankedMembers) =>
      guardFirebase(() => _remote.saveHistory(party, rankedMembers));

  @override
  Future<List<Party>> getPublicParties({required String excludeHostId}) =>
      guardFirebase(() => _remote.getPublicParties(excludeHostId));

  @override
  Stream<EntityChange<Party>> watchPublicParties(
          {required String excludeHostId}) =>
      _remote.watchPublicParties(excludeHostId);

  @override
  Stream<EntityChange<Party>> watchParty(String partyId) =>
      _remote.watchParty(partyId);

  @override
  Stream<EntityChange<PartyMember>> watchMembers(String partyId) =>
      _remote.watchMembers(partyId);
}
