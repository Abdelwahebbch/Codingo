import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// State of the multiplayer quiz party the user is in.
class PartyProvider with ChangeNotifier {
  PartyProvider({
    required this.authProvider,
    required UserProgress Function() currentProgress,
    required FindHostedParty findHostedParty,
    required CreateParty createParty,
    required LoadParty loadParty,
    required LeaveParty leaveParty,
    required JoinParty joinParty,
    required SetMemberReady setMemberReady,
    required KickMember kickMember,
    required StartPartyGame startPartyGame,
    required ReopenParty reopenParty,
    required GetPartyQuizzes getPartyQuizzes,
    required AnswerPartyQuestion answerPartyQuestion,
    required FinishPartyGame finishPartyGame,
    required GetPartyMembers getPartyMembers,
    required SavePartyHistory savePartyHistory,
    required GetPublicParties getPublicParties,
    required WatchParties watchParties,
    this.pollInterval = const Duration(seconds: 2),
    this.resultsTimeout = const Duration(seconds: 90),
  })  : _currentProgress = currentProgress,
        _findHostedParty = findHostedParty,
        _createParty = createParty,
        _loadParty = loadParty,
        _leaveParty = leaveParty,
        _joinParty = joinParty,
        _setMemberReady = setMemberReady,
        _kickMember = kickMember,
        _startPartyGame = startPartyGame,
        _reopenParty = reopenParty,
        _getPartyQuizzes = getPartyQuizzes,
        _answerPartyQuestion = answerPartyQuestion,
        _finishPartyGame = finishPartyGame,
        _getPartyMembers = getPartyMembers,
        _savePartyHistory = savePartyHistory,
        _getPublicParties = getPublicParties,
        _watchParties = watchParties;

  final AuthProvider authProvider;
  final UserProgress Function() _currentProgress;
  final FindHostedParty _findHostedParty;
  final CreateParty _createParty;
  final LoadParty _loadParty;
  final LeaveParty _leaveParty;
  final JoinParty _joinParty;
  final SetMemberReady _setMemberReady;
  final KickMember _kickMember;
  final StartPartyGame _startPartyGame;
  final ReopenParty _reopenParty;
  final GetPartyQuizzes _getPartyQuizzes;
  final AnswerPartyQuestion _answerPartyQuestion;
  final FinishPartyGame _finishPartyGame;
  final GetPartyMembers _getPartyMembers;
  final SavePartyHistory _savePartyHistory;
  final GetPublicParties _getPublicParties;
  final WatchParties _watchParties;

  /// How often [updateMembersDetails] polls for submitted answers, and the
  /// pause before a failed request is sent again.
  final Duration pollInterval;

  /// How long [updateMembersDetails] waits for slow or disconnected players.
  final Duration resultsTimeout;

  Party? _party;
  PartyMember? _partyMember;

  /// The party the user is in. Only valid after create, join or load.
  Party get party => _party!;

  /// The current user's own membership.
  PartyMember get partyMember => _partyMember!;

  bool get hasParty => _party != null;

  bool _isLeaving = false;

  /// True while the user is leaving on purpose, so screens can ignore the
  /// realtime deletion of their own membership.
  bool get isLeaving => _isLeaving;

  /// Incremented to stop a running [updateMembersDetails] loop.
  int _pollGeneration = 0;

  UserProgress get progress => _currentProgress();

  String get currentUserId => authProvider.currentUser!.id;

  bool get isHost => hasParty && party.hostId == currentUserId;

  PartyPlayer get _player => PartyPlayer(
        userId: currentUserId,
        username: authProvider.currentUser!.name,
        imageId: progress.imageId,
      );

  void _setSession(PartySession session) {
    _party = session.party;
    _partyMember = session.self;
    _isLeaving = false;
    notifyListeners();
  }

  // ------------------------------------------------------------ lifecycle

  /// Id of a party the user already hosts, or an empty string.
  Future<String> checkExistingParty() async =>
      await _findHostedParty(currentUserId) ?? '';

  /// Creates a party, leaving any other.
  Future<void> createParty({
    required String name,
    required int maxMembers,
    required String difficulty,
    required int totalRounds,
    required bool isPublic,
  }) async {
    _setSession(await _createParty(CreatePartyParams(
      host: _player,
      settings: PartySettings(
        name: name.trim(),
        maxMembers: maxMembers,
        difficulty: difficulty,
        totalRounds: totalRounds,
        isPublic: isPublic,
      ),
    )));
  }

  /// Opens the lobby of a party the user hosts. Returns false while its
  /// players are in the middle of a game.
  Future<bool> goToExistingParty(String partyId) async {
    final params = LoadPartyParams(partyId: partyId, userId: currentUserId);
    var session = await _loadParty(params);
    if (session.party.isPlaying(clock.now(), grace: resultsTimeout)) {
      return false;
    }
    if (session.party.isStarted) {
      // The last game is over. Loaded again because the lobby first sees the
      // last loaded version, and would start the old game.
      await _reopenParty(partyId);
      session = await _loadParty(params);
    }
    _setSession(session);
    return true;
  }

  /// Leaves the party. In the lobby, a host leaving closes it; after the
  /// start, another player becomes the host.
  Future<void> leaveLobby() async {
    _isLeaving = true;
    stopWaitingForResults();
    try {
      await _leaveParty(const NoParams());
      notifyListeners();
    } catch (e) {
      _isLeaving = false;
      debugPrint('PartyProvider.leaveLobby - error: $e');
      rethrow;
    }
  }

  /// Joins the party with [code]. Returns the party id, or one of
  /// "Party not found", "Party already Started", "Party is Full".
  Future<String> joinParty(String code) async {
    final result =
        await _joinParty(JoinPartyParams(code: code, player: _player));
    switch (result) {
      case PartyNotFound():
        return 'Party not found';
      case PartyAlreadyStarted():
        return 'Party already Started';
      case PartyFull():
        return 'Party is Full';
      case PartyJoined(:final session):
        _setSession(session);
        return session.party.partyId;
    }
  }

  /// Reloads the member list, catching players who joined before the
  /// realtime subscription was open.
  Future<void> refreshMembers() async {
    final remote = await _getPartyMembers(party.partyId);
    party.members = remote;
    final self = remote.where((m) => m.userId == currentUserId);
    if (self.isNotEmpty) partyMember.isReady = self.first.isReady;
    notifyListeners();
  }

  // ---------------------------------------------------------------- lobby

  Future<void> toggleReady() async {
    final newValue = !partyMember.isReady;
    _setReady(currentUserId, newValue);
    try {
      await _setMemberReady(
          SetMemberReadyParams(userId: currentUserId, isReady: newValue));
    } catch (e) {
      _setReady(currentUserId, !newValue);
      rethrow;
    }
  }

  void _setReady(String userId, bool isReady) {
    for (final m in party.members.where((m) => m.userId == userId)) {
      m.isReady = isReady;
    }
    if (userId == currentUserId) partyMember.isReady = isReady;
    notifyListeners();
  }

  Future<void> kickMember(String userId) async {
    await _kickMember(userId);
    deleteMemberFromLocal(userId);
  }

  Future<List<PartyQuizQuestion>> getQuiz() => _getPartyQuizzes(party.partyId);

  /// Has the questions written, then starts the game for everyone.
  Future<void> startParty() => _startPartyGame(party.partyId);

  Future<void> partyPlayAgain() => _reopenParty(party.partyId);

  // ----------------------------------------------------------------- game

  /// The user's answers in the current game, `null` where they gave none.
  List<int?> _answers = [];

  /// Clears the previous game before a new one with [questionCount]
  /// questions. The backend has reset the stored scores.
  void beginGame(int questionCount) {
    _answers = List.filled(questionCount, null);
    party.endedAt = null;
    for (final m in [...party.members, partyMember]) {
      m
        ..score = 0
        ..correctAnswers = 0
        ..totalAnswers = 0
        ..isSubmit = false;
    }
    notifyListeners();
  }

  /// Locks in the answer to [round] (from 1), `null` for none. Returns the
  /// index of the correct option.
  Future<int> answer(int round, int? index) {
    _answers[round - 1] = index;
    return _answerPartyQuestion(AnswerPartyQuestionParams(
        gameId: party.gameId, round: round, answer: index));
  }

  static const _finishAttempts = 3;

  /// Sends the answers and gets the score, trying again when it fails.
  Future<void> finishGame() async {
    final params =
        FinishPartyGameParams(gameId: party.gameId, answers: _answers);
    for (var attempt = 1;; attempt++) {
      try {
        final result = await _finishPartyGame(params);
        partyMember
          ..score = result.score
          ..correctAnswers = result.correctAnswers
          ..totalAnswers = result.totalAnswers
          ..isSubmit = true;
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('PartyProvider.finishGame - attempt $attempt: $e');
        if (attempt == _finishAttempts) rethrow;
        await Future<void>.delayed(pollInterval);
      }
    }
  }

  /// Polls the members until everyone has submitted, updating their scores
  /// as they arrive. Gives up after [resultsTimeout] (a player may have
  /// disconnected) or when [stopWaitingForResults] is called.
  ///
  /// A failed poll is tried again. Throws when the scores could not be
  /// loaded at the end.
  Future<void> updateMembersDetails() async {
    final generation = ++_pollGeneration;
    final deadline = clock.now().add(resultsTimeout);
    while (generation == _pollGeneration) {
      final isLast = !clock.now().isBefore(deadline);
      try {
        final remote = await _getPartyMembers(party.partyId);
        if (generation != _pollGeneration) return;
        _applyResults(remote);
        if (isLast || remote.every((m) => m.isSubmit)) break;
      } catch (e) {
        debugPrint('PartyProvider.updateMembersDetails - error: $e');
        if (isLast) rethrow;
      }
      await Future<void>.delayed(pollInterval);
    }
    party.endedAt ??= clock.now();
  }

  void _applyResults(List<PartyMember> remote) {
    for (final r in remote) {
      for (final local in party.members.where((m) => m.userId == r.userId)) {
        local
          ..score = r.score
          ..correctAnswers = r.correctAnswers
          ..totalAnswers = r.totalAnswers
          ..isSubmit = r.isSubmit;
      }
    }
    // Players who left mid-game are no longer ranked.
    final remoteIds = remote.map((m) => m.userId).toSet();
    party.members.removeWhere((m) => !remoteIds.contains(m.userId));
    notifyListeners();
  }

  void stopWaitingForResults() => _pollGeneration++;

  /// Members sorted by score, best first. Equal scores are sorted by id, so
  /// every player sees the same order.
  List<PartyMember> get ranking => List.of(party.members)
    ..sort((a, b) => a.score == b.score
        ? a.userId.compareTo(b.userId)
        : b.score.compareTo(a.score));

  Future<void> savePartyHistory(List<PartyMember> rankedMembers) {
    return _savePartyHistory(
        SavePartyHistoryParams(party: party, rankedMembers: rankedMembers));
  }

  // ------------------------------------------------------- public parties

  Future<List<Party>> fetchPublicParties() => _getPublicParties(currentUserId);

  Stream<EntityChange<Party>> watchPublicParties() =>
      _watchParties.publicParties(currentUserId);

  /// Changes to the current party row (start, reset, deletion).
  Stream<EntityChange<Party>> watchParty() =>
      _watchParties.party(party.partyId);

  /// Members joining, leaving and toggling ready in the current party.
  Stream<EntityChange<PartyMember>> watchMembers() =>
      _watchParties.members(party.partyId);

  // -------------------------------------------- realtime-driven updates

  /// Adds a member, or replaces them if already listed.
  void addMember(PartyMember member) {
    final index = party.members.indexWhere((m) => m.userId == member.userId);
    if (index == -1) {
      party.members.add(member);
    } else {
      party.members[index] = member;
    }
    notifyListeners();
  }

  void updateMemberReady(String userId, bool isReady) =>
      _setReady(userId, isReady);

  /// Takes over what can change in the party row: the game and the host.
  void updateParty(Party remote) {
    party
      ..isStarted = remote.isStarted
      ..gameId = remote.gameId
      ..startedAt = remote.startedAt
      ..hostId = remote.hostId
      ..hostName = remote.hostName;
    notifyListeners();
  }

  void deleteMemberFromLocal(String memberId) {
    party.members.removeWhere((m) => m.userId == memberId);
    notifyListeners();
  }
}

/// Positions in a list sorted by score, where equal scores share a place.
extension PartyRanking on List<PartyMember> {
  /// Place of [member], from 1.
  int placeOf(PartyMember member) =>
      1 + where((m) => m.score > member.score).length;

  /// Everyone with the best score, or nobody when no point was made.
  List<PartyMember> get winners =>
      where((m) => m.score > 0 && placeOf(m) == 1).toList();
}
