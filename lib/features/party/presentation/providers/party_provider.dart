import 'package:flutter/foundation.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';

/// State of the multiplayer quiz party the user is in.
class PartyProvider with ChangeNotifier {
  PartyProvider({
    required this.authProvider,
    required ProgressProvider progressProvider,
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
    required GetPartyMembers getPartyMembers,
    required SavePartyHistory savePartyHistory,
    required GetPublicParties getPublicParties,
    required WatchParties watchParties,
  })  : _progressProvider = progressProvider,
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
        _getPartyMembers = getPartyMembers,
        _savePartyHistory = savePartyHistory,
        _getPublicParties = getPublicParties,
        _watchParties = watchParties;

  final AuthProvider authProvider;
  final ProgressProvider _progressProvider;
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
  final GetPartyMembers _getPartyMembers;
  final SavePartyHistory _savePartyHistory;
  final GetPublicParties _getPublicParties;
  final WatchParties _watchParties;

  late Party party;

  /// The current user's own membership.
  late PartyMember partyMember;

  UserProgress get progress => _progressProvider.progress;

  String get _userId => authProvider.currentUser!.id;

  PartyPlayer get _player => PartyPlayer(
        userId: _userId,
        username: authProvider.currentUser!.name,
        imageId: progress.imageId,
      );

  void _setSession(PartySession session) {
    party = session.party;
    partyMember = session.self;
  }

  /// Id of a party the user already hosts, or an empty string.
  Future<String> checkExistingParty() async =>
      await _findHostedParty(_userId) ?? '';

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
      name: name,
      maxMembers: maxMembers,
      difficulty: difficulty,
      gameMode: gameMode,
      totalRounds: totalRounds,
      isPublic: isPublic,
    )));
    notifyListeners();
  }

  /// Leaves any party the user is still a member of.
  Future<void> checkExistingPartyMember() => _leaveCurrentMembership(_userId);

  Future<void> goToExistingParty(String partyId) async {
    _setSession(
        await _loadParty(LoadPartyParams(partyId: partyId, userId: _userId)));
  }

  /// Leaves the current party, or closes the hosted party [partyId].
  Future<void> leaveLobby(String? partyId) async {
    try {
      await _leaveParty(LeavePartyParams(
          userId: _userId, party: partyId == null ? party : null, partyId: partyId));
      notifyListeners();
    } catch (e) {
      debugPrint('PartyProvider.leaveLobby - error: $e');
      rethrow;
    }
  }

  /// Joins the party with [code]. Returns the party id, or one of
  /// "Party not found", "Party already Started", "Party is Full".
  Future<String> joinParty(String code) async {
    try {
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
          notifyListeners();
          return session.party.partyId;
      }
    } catch (e) {
      debugPrint('PartyProvider.joinParty - error: $e');
      rethrow;
    }
  }

  Future<void> deleteAllMembers() => _removeAllMembers(party);

  Future<List<PartyQuizQuestion>> getQuiz() => _getPartyQuizzes(party.partyId);

  /// Asks the backend to generate this party's questions.
  Future<void> requestQuizzes() => _requestPartyQuizzes(party);

  Future<void> toggleReady() async {
    var isReady = false;
    for (final member in party.members.where((m) => m.userId == _userId)) {
      isReady = member.isReady;
      member.isReady = !isReady;
      partyMember.isReady = !isReady;
    }
    await _setMemberReady(SetMemberReadyParams(userId: _userId, isReady: !isReady));
  }

  Future<void> startParty() => _setPartyStarted(
      SetPartyStartedParams(partyId: party.partyId, isStarted: true));

  Future<void> partyPlayAgain() => _setPartyStarted(
      SetPartyStartedParams(partyId: party.partyId, isStarted: false));

  Future<void> kickMember(String userId) async {
    await _kickMember(userId);
    deleteMemberFromLocal(userId);
  }

  Future<void> submitAnswer(PartyMember result) async {
    partyMember
      ..score = result.score
      ..correctAnswers = result.correctAnswers
      ..totalAnswers = result.totalAnswers;
    await _submitPartyResults(partyMember);
    notifyListeners();
  }

  /// Polls the members every 2 seconds until all have submitted, updating
  /// their scores as they arrive.
  Future<void> updateMembersDetails() async {
    var allSubmitted = false;
    while (!allSubmitted) {
      allSubmitted = true;
      await Future.delayed(const Duration(seconds: 2));
      final remote = await _getPartyMembers(party.partyId);
      for (final r in remote) {
        for (final local in party.members.where((m) => m.userId == r.userId)) {
          local
            ..score = r.score
            ..correctAnswers = r.correctAnswers
            ..totalAnswers = r.totalAnswers
            ..isSubmit = r.isSubmit;
          if (!local.isSubmit) allSubmitted = false;
        }
        if (!allSubmitted) break;
      }
      notifyListeners();
    }
  }

  Future<void> savePartyHistory(List<PartyMember> rankedMembers) {
    return _savePartyHistory(
        SavePartyHistoryParams(party: party, rankedMembers: rankedMembers));
  }

  // ---------------------------------------------------- public parties

  Future<List<Party>> fetchPublicParties() => _getPublicParties(_userId);

  Stream<EntityChange<Party>> watchPublicParties() =>
      _watchParties.publicParties(_userId);

  /// Changes to the current party row (start, reset, deletion).
  Stream<EntityChange<Party>> watchParty() => _watchParties.party(party.partyId);

  /// Members joining, leaving and toggling ready in the current party.
  Stream<EntityChange<PartyMember>> watchMembers() =>
      _watchParties.members(party.partyId);

  // ------------------------------------------------------ local updates

  void toggleReadyLocaly(int memberIndex, bool isReady) {
    party.members[memberIndex].isReady = isReady;
    if (party.members[memberIndex].userId == _userId) {
      partyMember.isReady = isReady;
    }
    notifyListeners();
  }

  void addMember(PartyMember member) {
    party.members.add(member);
    notifyListeners();
  }

  void changeIsStartedLocaly() {
    party.isStarted = !party.isStarted;
    notifyListeners();
  }

  void deleteMemberFromLocal(String memberId) {
    party.members.removeWhere((m) => m.userId == memberId);
    notifyListeners();
  }
}
