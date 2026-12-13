import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

/// The current player.
class PartyPlayer {
  const PartyPlayer(
      {required this.userId, required this.username, required this.imageId});
  final String userId;
  final String username;
  final String imageId;
}

/// What the host chose for a new party.
class PartySettings {
  const PartySettings({
    required this.name,
    required this.maxMembers,
    required this.difficulty,
    required this.totalRounds,
    required this.isPublic,
  });
  final String name;
  final int maxMembers;
  final String difficulty;
  final int totalRounds;
  final bool isPublic;
}

enum JoinStatus { joined, notFound, started, full }

/// A player's result, computed by the backend.
typedef GameResult = ({int score, int correctAnswers, int totalAnswers});

abstract interface class PartyRepository {
  /// Id of a party hosted by [hostId], or `null` if there is none.
  Future<String?> findHostedPartyId(String hostId);

  /// Creates a party hosted by [host], who leaves any other party. Returns
  /// its id.
  Future<String> createParty(PartyPlayer host, PartySettings settings);

  /// Adds [player] to the party with this code, in any case. They leave any
  /// other party, unless joining fails. The id is set when joined.
  Future<({JoinStatus status, String? partyId})> joinParty(
      String code, PartyPlayer player);

  /// Takes the current user out of their party.
  Future<void> leaveParty();

  /// Removes another player from the party the current user hosts.
  Future<void> kickMember(String userId);

  /// Throws `NotFoundFailure` when the party was closed.
  Future<Party> getParty(String partyId);

  Future<List<PartyMember>> getMembers(String partyId);

  Future<void> setMemberReady(String userId, bool isReady);

  /// Writes the questions for the party, then starts the game.
  Future<void> startGame(String partyId);

  /// Brings everyone back to the lobby.
  Future<void> reopenParty(String partyId);

  Future<List<PartyQuizQuestion>> getQuizzes(String partyId);

  /// Locks in the answer to a round (from 1), `null` for none. Returns the
  /// index of the correct option.
  Future<int> answerQuestion(String gameId, int round, int? answer);

  /// Ends the game for the current user. [answers] repeats all their
  /// answers, in case some did not arrive before.
  Future<GameResult> finishGame(String gameId, List<int?> answers);

  Future<void> saveHistory(Party party, List<PartyMember> rankedMembers);

  Future<List<Party>> getPublicParties({required String excludeHostId});

  Stream<EntityChange<Party>> watchPublicParties(
      {required String excludeHostId});

  Stream<EntityChange<Party>> watchParty(String partyId);

  Stream<EntityChange<PartyMember>> watchMembers(String partyId);
}
