import 'package:flutter/foundation.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// State of the multiplayer quiz party the user is in.
class PartyProvider with ChangeNotifier {
  PartyProvider({
    required this.authProvider,
    required UserProgress Function() currentProgress,
    required FindHostedParty findHostedParty,
    required CreateParty createParty,
    required LeaveCurrentMembership leaveCurrentMembership,
    required LoadParty loadParty,
    required LeaveParty leaveParty,
    required RemoveAllMembers removeAllMembers,
    required JoinParty joinParty,
    required SetMemberReady setMemberReady,
    required SetPartyStarted setPartyStarted,
    required KickMember kickMember,
    required GetPartyQuizzes getPartyQuizzes,
    required RequestPartyQuizzes requestPartyQuizzes,
    required SubmitPartyResults submitPartyResults,
    required ResetPartyResults resetPartyResults,
    required GetPartyMembers getPartyMembers,
    required SavePartyHistory savePartyHistory,
    required GetPublicParties getPublicParties,
    required WatchParties watchParties,
    this.pollInterval = const Duration(seconds: 2),
    this.resultsTimeout = const Duration(seconds: 90),
  })  : _currentProgress = currentProgress,
        _findHostedParty = findHostedParty,
        _createParty = createParty,
        _leaveCurrentMembership = leaveCurrentMembership,
        _loadParty = loadParty,
        _leaveParty = leaveParty,
        _removeAllMembers = removeAllMembers,
        _joinParty = joinParty,
        _setMemberReady = setMemberReady,
        _setPartyStarted = setPartyStarted,
        _kickMember = kickMember,
        _getPartyQuizzes = getPartyQuizzes,
        _requestPartyQuizzes = requestPartyQuizzes,
        _submitPartyResults = submitPartyResults,
        _resetPartyResults = resetPartyResults,
        _getPartyMembers = getPartyMembers,
        _savePartyHistory = savePartyHistory,
        _getPublicParties = getPublicParties,
        _watchParties = watchParties;

  final AuthProvider authProvider;
  final UserProgress Function() _currentProgress;
  final FindHostedParty _findHostedParty;
  final CreateParty _createParty;
  final LeaveCurrentMembership _leaveCurrentMembership;
  final LoadParty _loadParty;
  final LeaveParty _leaveParty;
  final RemoveAllMembers _removeAllMembers;
  final JoinParty _joinParty;
  final SetMemberReady _setMemberReady;
  final SetPartyStarted _setPartyStarted;
  final KickMember _kickMember;
  final GetPartyQuizzes _getPartyQuizzes;
  final RequestPartyQuizzes _requestPartyQuizzes;
  final SubmitPartyResults _submitPartyResults;
  final ResetPartyResults _resetPartyResults;
  final GetPartyMembers _getPartyMembers;
  final SavePartyHistory _savePartyHistory;
  final GetPublicParties _getPublicParties;
  final WatchParties _watchParties;

  /// How often [updateMembersDetails] polls for submitted answers.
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

  Future<void> createParty({
    required String name,
    required int maxMembers,
    required String difficulty,
    required String gameMode,
    required int totalRounds,
    required bool isPublic,
  }) async {
    _setSession(await _createParty(CreatePartyParams(
      host: _player,
      name: name.trim(),
      maxMembers: maxMembers,
      difficulty: difficulty,
      gameMode: gameMode,
      totalRounds: totalRounds,
      isPublic: isPublic,
    )));
  }

  /// Leaves any party the user is still a member of.
  Future<void> checkExistingPartyMember() =>
      _leaveCurrentMembership(currentUserId);

  Future<void> goToExistingParty(String partyId) async {
    _setSession(await _loadParty(
        LoadPartyParams(partyId: partyId, userId: currentUserId)));
  }

  /// Leaves the current party, or closes the hosted party [partyId].
  Future<void> leaveLobby(String? partyId) async {
    _isLeaving = true;
    stopWaitingForResults();
    try {
      await _leaveParty(LeavePartyParams(
          userId: currentUserId,
          party: partyId == null ? party : null,
          partyId: partyId));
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

  Future<void> deleteAllMembers() => _removeAllMembers(party);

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

  /// Asks the backend to generate this party's questions.
  Future<void> requestQuizzes() => _requestPartyQuizzes(party);

  Future<List<PartyQuizQuestion>> getQuiz() => _getPartyQuizzes(party.partyId);

  Future<void> startParty() => _setPartyStarted(
      SetPartyStartedParams(partyId: party.partyId, isStarted: true));

  Future<void> partyPlayAgain() => _setPartyStarted(
      SetPartyStartedParams(partyId: party.partyId, isStarted: false));

  // ----------------------------------------------------------------- game

  /// Resets scores before a game so a replay does not reuse the previous
  /// game's points or "submitted" flags.
  Future<void> beginGame() async {
    party.startedAt = DateTime.now();
    party.endedAt = null;
    for (final m in [...party.members, partyMember]) {
      m
        ..score = 0
        ..correctAnswers = 0
        ..totalAnswers = 0
        ..isSubmit = false;
    }
    notifyListeners();
    await _resetPartyResults(currentUserId);
  }

  /// Records one answered round for the current user.
  void recordAnswer({required bool isCorrect}) {
    partyMember
      ..score += isCorrect ? 10 : 0
      ..correctAnswers += isCorrect ? 1 : 0
      ..totalAnswers += 1;
  }

  Future<void> submitAnswer() async {
    partyMember.isSubmit = true;
    await _submitPartyResults(partyMember);
    notifyListeners();
  }

  /// Polls the members until everyone has submitted, updating their scores
  /// as they arrive. Gives up after [resultsTimeout] (a player may have
  /// disconnected) or when [stopWaitingForResults] is called.
  Future<void> updateMembersDetails() async {
    final generation = ++_pollGeneration;
    final deadline = DateTime.now().add(resultsTimeout);
    while (generation == _pollGeneration) {
      final remote = await _getPartyMembers(party.partyId);
      if (generation != _pollGeneration) return;
      var allSubmitted = true;
      for (final r in remote) {
        for (final local in party.members.where((m) => m.userId == r.userId)) {
          local
            ..score = r.score
            ..correctAnswers = r.correctAnswers
            ..totalAnswers = r.totalAnswers
            ..isSubmit = r.isSubmit;
        }
        if (!r.isSubmit) allSubmitted = false;
      }
      // Players who left mid-game are no longer ranked.
      final remoteIds = remote.map((m) => m.userId).toSet();
      party.members.removeWhere((m) => !remoteIds.contains(m.userId));
      notifyListeners();
      if (allSubmitted || !DateTime.now().isBefore(deadline)) break;
      await Future.delayed(pollInterval);
    }
    party.endedAt ??= DateTime.now();
  }

  void stopWaitingForResults() => _pollGeneration++;

  /// Members sorted by score, best first.
  List<PartyMember> get ranking =>
      List.of(party.members)..sort((a, b) => b.score.compareTo(a.score));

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

  void setStartedLocally(bool isStarted) {
    party.isStarted = isStarted;
    notifyListeners();
  }

  void deleteMemberFromLocal(String memberId) {
    party.members.removeWhere((m) => m.userId == memberId);
    notifyListeners();
  }
}
