import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

/// A party together with the current player's own membership.
class PartySession {
  const PartySession({required this.party, required this.self});
  final Party party;

  /// A copy of the player's row in [Party.members].
  final PartyMember self;
}

class FindHostedParty implements UseCase<String?, String> {
  const FindHostedParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<String?> call(String hostId) => _repository.findHostedPartyId(hostId);
}

class LoadPartyParams {
  const LoadPartyParams({required this.partyId, required this.userId});
  final String partyId;
  final String userId;
}

/// Loads a party the player belongs to.
class LoadParty implements UseCase<PartySession, LoadPartyParams> {
  const LoadParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<PartySession> call(LoadPartyParams p) async {
    final [party as Party, members as List<PartyMember>] =
        await Future.wait<Object>([
      _repository.getParty(p.partyId),
      _repository.getMembers(p.partyId),
    ]);
    party.members = members;
    for (final member in members) {
      if (member.userId == p.userId) {
        return PartySession(party: party, self: member.copy());
      }
    }
    throw const NotFoundFailure('Not a member of this party');
  }
}

class CreatePartyParams {
  const CreatePartyParams({required this.host, required this.settings});
  final PartyPlayer host;
  final PartySettings settings;
}

/// Creates a party hosted by the current player and joins it.
class CreateParty implements UseCase<PartySession, CreatePartyParams> {
  const CreateParty(this._repository, this._loadParty);
  final PartyRepository _repository;
  final LoadParty _loadParty;

  @override
  Future<PartySession> call(CreatePartyParams p) async {
    final partyId = await _repository.createParty(p.host, p.settings);
    return _loadParty(LoadPartyParams(partyId: partyId, userId: p.host.userId));
  }
}

class LeaveParty implements UseCase<void, NoParams> {
  const LeaveParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(NoParams params) => _repository.leaveParty();
}

sealed class JoinPartyResult {
  const JoinPartyResult();
}

class PartyJoined extends JoinPartyResult {
  const PartyJoined(this.session);
  final PartySession session;
}

class PartyNotFound extends JoinPartyResult {
  const PartyNotFound();
}

class PartyAlreadyStarted extends JoinPartyResult {
  const PartyAlreadyStarted();
}

class PartyFull extends JoinPartyResult {
  const PartyFull();
}

class JoinPartyParams {
  const JoinPartyParams({required this.code, required this.player});
  final String code;
  final PartyPlayer player;
}

class JoinParty implements UseCase<JoinPartyResult, JoinPartyParams> {
  const JoinParty(this._repository, this._loadParty);
  final PartyRepository _repository;
  final LoadParty _loadParty;

  @override
  Future<JoinPartyResult> call(JoinPartyParams p) async {
    final (:status, :partyId) = await _repository.joinParty(p.code, p.player);
    return switch (status) {
      JoinStatus.notFound => const PartyNotFound(),
      JoinStatus.started => const PartyAlreadyStarted(),
      JoinStatus.full => const PartyFull(),
      JoinStatus.joined => PartyJoined(await _loadParty(
          LoadPartyParams(partyId: partyId!, userId: p.player.userId))),
    };
  }
}

class SetMemberReadyParams {
  const SetMemberReadyParams({required this.userId, required this.isReady});
  final String userId;
  final bool isReady;
}

class SetMemberReady implements UseCase<void, SetMemberReadyParams> {
  const SetMemberReady(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(SetMemberReadyParams p) =>
      _repository.setMemberReady(p.userId, p.isReady);
}

class KickMember implements UseCase<void, String> {
  const KickMember(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String userId) => _repository.kickMember(userId);
}

class StartPartyGame implements UseCase<void, String> {
  const StartPartyGame(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String partyId) => _repository.startGame(partyId);
}

/// Brings everyone back to the lobby, to play again.
class ReopenParty implements UseCase<void, String> {
  const ReopenParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String partyId) => _repository.reopenParty(partyId);
}

class GetPartyQuizzes implements UseCase<List<PartyQuizQuestion>, String> {
  const GetPartyQuizzes(this._repository);
  final PartyRepository _repository;

  @override
  Future<List<PartyQuizQuestion>> call(String partyId) =>
      _repository.getQuizzes(partyId);
}

class AnswerPartyQuestionParams {
  const AnswerPartyQuestionParams(
      {required this.gameId, required this.round, required this.answer});
  final String gameId;
  final int round;
  final int? answer;
}

/// Locks in an answer and returns the index of the correct option.
class AnswerPartyQuestion implements UseCase<int, AnswerPartyQuestionParams> {
  const AnswerPartyQuestion(this._repository);
  final PartyRepository _repository;

  @override
  Future<int> call(AnswerPartyQuestionParams p) =>
      _repository.answerQuestion(p.gameId, p.round, p.answer);
}

class FinishPartyGameParams {
  const FinishPartyGameParams({required this.gameId, required this.answers});
  final String gameId;
  final List<int?> answers;
}

class FinishPartyGame implements UseCase<GameResult, FinishPartyGameParams> {
  const FinishPartyGame(this._repository);
  final PartyRepository _repository;

  @override
  Future<GameResult> call(FinishPartyGameParams p) =>
      _repository.finishGame(p.gameId, p.answers);
}

class GetPartyMembers implements UseCase<List<PartyMember>, String> {
  const GetPartyMembers(this._repository);
  final PartyRepository _repository;

  @override
  Future<List<PartyMember>> call(String partyId) =>
      _repository.getMembers(partyId);
}

class SavePartyHistoryParams {
  const SavePartyHistoryParams(
      {required this.party, required this.rankedMembers});
  final Party party;
  final List<PartyMember> rankedMembers;
}

class SavePartyHistory implements UseCase<void, SavePartyHistoryParams> {
  const SavePartyHistory(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(SavePartyHistoryParams p) =>
      _repository.saveHistory(p.party, p.rankedMembers);
}

class GetPublicParties implements UseCase<List<Party>, String> {
  const GetPublicParties(this._repository);
  final PartyRepository _repository;

  /// [excludeHostId]: the current user, whose own parties are hidden.
  @override
  Future<List<Party>> call(String excludeHostId) =>
      _repository.getPublicParties(excludeHostId: excludeHostId);
}

/// Realtime streams. Cancelling a stream closes its subscription.
class WatchParties {
  const WatchParties(this._repository);
  final PartyRepository _repository;

  Stream<EntityChange<Party>> publicParties(String excludeHostId) =>
      _repository.watchPublicParties(excludeHostId: excludeHostId);

  Stream<EntityChange<Party>> party(String partyId) =>
      _repository.watchParty(partyId);

  Stream<EntityChange<PartyMember>> members(String partyId) =>
      _repository.watchMembers(partyId);
}
