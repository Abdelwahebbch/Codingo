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
  Future<String?> findHostedPartyId(String hostId) =>
      guardFirebase(() => _remote.findHostedPartyId(hostId));

  @override
  Future<String> createParty(PartyPlayer host, PartySettings settings) =>
      _remote.createParty(host, settings);

  @override
  Future<({JoinStatus status, String? partyId})> joinParty(
          String code, PartyPlayer player) =>
      _remote.joinParty(code, player);

  @override
  Future<void> leaveParty() => _remote.leaveParty();

  @override
  Future<void> kickMember(String userId) => _remote.kickMember(userId);

  @override
  Future<Party> getParty(String partyId) =>
      guardFirebase(() => _remote.getParty(partyId));

  @override
  Future<List<PartyMember>> getMembers(String partyId) =>
      guardFirebase(() => _remote.getMembers(partyId));

  @override
  Future<void> setMemberReady(String userId, bool isReady) =>
      guardFirebase(() => _remote.updateMember(userId, {'isReady': isReady}));

  @override
  Future<void> startGame(String partyId) => _remote.startGame(partyId);

  @override
  Future<void> reopenParty(String partyId) =>
      guardFirebase(() => _remote.updateParty(partyId, {'isStarted': false}));

  @override
  Future<List<PartyQuizQuestion>> getQuizzes(String partyId) =>
      guardFirebase(() => _remote.getQuizzes(partyId));

  @override
  Future<int> answerQuestion(String gameId, int round, int? answer) =>
      _remote.answerQuestion(gameId, round, answer);

  @override
  Future<GameResult> finishGame(String gameId, List<int?> answers) =>
      _remote.finishGame(gameId, answers);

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
