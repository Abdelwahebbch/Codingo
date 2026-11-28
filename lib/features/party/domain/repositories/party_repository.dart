import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

abstract interface class PartyRepository {
  /// A new unique id for a party.
  String newPartyId();

  /// Id of a party hosted by [hostId], or `null` if there is none.
  Future<String?> findHostedPartyId(String hostId);

  Future<void> createParty(Party party);

  Future<Party> getParty(String partyId);

  Future<Party?> findPartyByCode(String code);

  Future<List<PartyMember>> getMembers(String partyId);

  /// Throws `NotFoundFailure` when the user is in no party.
  Future<PartyMember> getMember(String userId);

  /// Adds [member] to [partyId]. Members are keyed by user id.
  Future<void> addMember(String partyId, PartyMember member,
      {bool includeSubmitFlag = true});

  Future<void> removeMember(String userId);

  Future<void> deleteParty(String partyId);

  Future<void> setStarted(String partyId, bool isStarted);

  Future<void> setMemberReady(String userId, bool isReady);

  Future<void> submitResults(PartyMember member);

  /// Clears the member's score and submitted flag before a new game.
  Future<void> resetResults(String userId);

  Future<List<PartyQuizQuestion>> getQuizzes(String partyId);

  /// Asks the backend to generate the quiz questions for [party].
  Future<void> requestQuizzes(Party party, String difficulty);

  Future<void> saveHistory(Party party, List<PartyMember> rankedMembers);

  Future<List<Party>> getPublicParties({required String excludeHostId});

  Stream<EntityChange<Party>> watchPublicParties(
      {required String excludeHostId});

  Stream<EntityChange<Party>> watchParty(String partyId);

  Stream<EntityChange<PartyMember>> watchMembers(String partyId);
}
