import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

/// The current player.
class PartyPlayer {
  const PartyPlayer(
      {required this.userId, required this.username, required this.imageId});
  final String userId;
  final String username;
  final String imageId;

  PartyMember toNewMember() => PartyMember(
      userId: userId,
      username: username,
      imageId: imageId,
      joinedAt: DateTime.now());
}

/// A party together with the current player's own membership.
class PartySession {
  const PartySession({required this.party, required this.self});
  final Party party;
  final PartyMember self;
}

class FindHostedParty implements UseCase<String?, String> {
  const FindHostedParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<String?> call(String hostId) => _repository.findHostedPartyId(hostId);
}

class CreatePartyParams {
  const CreatePartyParams({
    required this.host,
    required this.name,
    required this.maxMembers,
    required this.difficulty,
    required this.gameMode,
    required this.totalRounds,
    required this.isPublic,
  });
  final PartyPlayer host;
  final String name;
  final int maxMembers;
  final String difficulty;
  final String gameMode;
  final int totalRounds;
  final bool isPublic;
}

/// Creates a party hosted by the current player and joins it.
class CreateParty implements UseCase<PartySession, CreatePartyParams> {
  const CreateParty(this._repository);
  final PartyRepository _repository;

  /// Join code: 3 characters of the host id + 3 of the party id, in lower
  /// case like [JoinParty.normalizeCode] expects.
  static String joinCode(String hostId, String partyId) =>
      (hostId.substring(1, 4) + partyId.substring(17, 20)).toLowerCase();

  @override
  Future<PartySession> call(CreatePartyParams p) async {
    final partyId = _repository.newPartyId();
    final party = Party(
      partyId: partyId,
      partyCode: joinCode(p.host.userId, partyId),
      partyName: p.name,
      hostId: p.host.userId,
      hostName: p.host.username,
      maxMembers: p.maxMembers,
      difficulty: p.difficulty,
      gameMode: p.gameMode,
      totalRounds: p.totalRounds,
      members: [p.host.toNewMember()],
      isPublic: p.isPublic,
    );
    final self = p.host.toNewMember();
    await _repository.createParty(party);
    await _repository.addMember(partyId, self);
    return PartySession(party: party, self: self);
  }
}

/// Removes the player from any party they are still a member of.
class LeaveCurrentMembership implements UseCase<void, String> {
  const LeaveCurrentMembership(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String userId) async {
    try {
      await _repository.getMember(userId);
      await _repository.removeMember(userId);
    } catch (_) {
      // Not in a party: nothing to leave.
    }
  }
}

class LoadPartyParams {
  const LoadPartyParams({required this.partyId, required this.userId});
  final String partyId;
  final String userId;
}

/// Loads a party the player already belongs to.
class LoadParty implements UseCase<PartySession, LoadPartyParams> {
  const LoadParty(this._repository);
  final PartyRepository _repository;

  @override
  Future<PartySession> call(LoadPartyParams p) async {
    final party = await _repository.getParty(p.partyId);
    party.members = await _repository.getMembers(p.partyId);
    final self = await _repository.getMember(p.userId);
    return PartySession(party: party, self: self);
  }
}

class LeavePartyParams {
  const LeavePartyParams({required this.userId, this.party, this.partyId});
  final String userId;

  /// The party in the lobby, used when [partyId] is null.
  final Party? party;

  /// A previously hosted party to close instead.
  final String? partyId;
}

/// Leaves a party. A host leaving closes the party for everyone.
class LeaveParty implements UseCase<void, LeavePartyParams> {
  const LeaveParty(this._repository, this._removeAllMembers);
  final PartyRepository _repository;
  final RemoveAllMembers _removeAllMembers;

  @override
  Future<void> call(LeavePartyParams p) async {
    if (p.partyId != null) {
      await _repository.deleteParty(p.partyId!);
      await _repository.removeMember(p.userId);
      return;
    }
    final party = p.party!;
    if (party.hostId.contains(p.userId)) {
      await _repository.deleteParty(party.partyId);
      await _removeAllMembers(party);
    } else {
      await _repository.removeMember(p.userId);
    }
  }
}

class RemoveAllMembers implements UseCase<void, Party> {
  const RemoveAllMembers(this._repository);
  final PartyRepository _repository;

  /// Removes every member stored for the party, plus any known locally
  /// (the local list can miss players who joined moments ago).
  @override
  Future<void> call(Party party) async {
    final ids = {
      ...party.members.map((m) => m.userId),
      ...(await _repository.getMembers(party.partyId)).map((m) => m.userId),
    };
    await Future.wait(ids.map((id) => _repository
        .removeMember(id)
        .catchError((Object _) {}, test: (e) => e is NotFoundFailure)));
    party.members.clear();
  }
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
  const JoinParty(this._repository);
  final PartyRepository _repository;

  /// Codes are stored in lower case; accept any case and spaces.
  static String normalizeCode(String code) =>
      code.replaceAll(' ', '').toLowerCase();

  @override
  Future<JoinPartyResult> call(JoinPartyParams p) async {
    final party = await _repository.findPartyByCode(normalizeCode(p.code));
    if (party == null) return const PartyNotFound();
    if (party.isStarted) return const PartyAlreadyStarted();

    final members = await _repository.getMembers(party.partyId);
    if (members.length >= party.maxMembers) return const PartyFull();

    await _repository.addMember(party.partyId, p.player.toNewMember(),
        includeSubmitFlag: false);
    final self = p.player.toNewMember();
    party.members = [...members, self];
    return PartyJoined(PartySession(party: party, self: self));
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

class SetPartyStartedParams {
  const SetPartyStartedParams({required this.partyId, required this.isStarted});
  final String partyId;
  final bool isStarted;
}

class SetPartyStarted implements UseCase<void, SetPartyStartedParams> {
  const SetPartyStarted(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(SetPartyStartedParams p) =>
      _repository.setStarted(p.partyId, p.isStarted);
}

class KickMember implements UseCase<void, String> {
  const KickMember(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String userId) => _repository.removeMember(userId);
}

class GetPartyQuizzes implements UseCase<List<PartyQuizQuestion>, String> {
  const GetPartyQuizzes(this._repository);
  final PartyRepository _repository;

  @override
  Future<List<PartyQuizQuestion>> call(String partyId) =>
      _repository.getQuizzes(partyId);
}

class RequestPartyQuizzes implements UseCase<void, Party> {
  const RequestPartyQuizzes(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(Party party) =>
      _repository.requestQuizzes(party, party.difficulty);
}

class SubmitPartyResults implements UseCase<void, PartyMember> {
  const SubmitPartyResults(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(PartyMember member) => _repository.submitResults(member);
}

class ResetPartyResults implements UseCase<void, String> {
  const ResetPartyResults(this._repository);
  final PartyRepository _repository;

  @override
  Future<void> call(String userId) => _repository.resetResults(userId);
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
