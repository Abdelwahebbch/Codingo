import 'dart:async';

import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

/// In-memory backend shared by several players, following the rules of
/// `functions/src/party.js`. Use [as] for the repository of one player.
class FakePartyBackend {
  final parties = <String, Party>{};
  final memberRows = <String, ({String partyId, PartyMember member})>{};
  final history = <List<PartyMember>>[];

  /// Correct options of a game; option 0 everywhere by default.
  List<int>? nextCorrect;
  final _correct = <String, List<int>>{};
  final _answers = <String, List<int?>>{};
  int _ids = 0;

  /// Number of upcoming calls of a repository method that fail, by name.
  final _failures = <String, int>{};

  /// Optional hook to change rows between polls in tests.
  void Function(int call)? onGetMembers;
  int getMembersCalls = 0;

  final partyEvents = StreamController<EntityChange<Party>>.broadcast();
  final memberEvents = StreamController<EntityChange<PartyMember>>.broadcast();

  FakePartyRepository as(String userId) => FakePartyRepository(this, userId);

  void failNext(String method, [int times = 1]) => _failures[method] = times;

  void _mayFail(String method) {
    final left = _failures[method] ?? 0;
    if (left == 0) return;
    _failures[method] = left - 1;
    throw const NetworkFailure();
  }

  /// Rows are returned by id, like Firestore does.
  List<PartyMember> membersOf(String partyId) => [
        for (final row in memberRows.values)
          if (row.partyId == partyId) row.member.copy()
      ]..sort((a, b) => a.userId.compareTo(b.userId));

  Party copyParty(Party p) => Party(
        partyId: p.partyId,
        partyCode: p.partyCode,
        partyName: p.partyName,
        hostId: p.hostId,
        hostName: p.hostName,
        maxMembers: p.maxMembers,
        difficulty: p.difficulty,
        totalRounds: p.totalRounds,
        isStarted: p.isStarted,
        gameId: p.gameId,
        startedAt: p.startedAt,
        isPublic: p.isPublic,
        nbMembers: membersOf(p.partyId).length,
      );

  void _changed(Party p) =>
      partyEvents.add(EntityChange(ChangeType.update, copyParty(p)));

  void _addMember(String partyId, PartyPlayer player) {
    final member = PartyMember(
        userId: player.userId,
        username: player.username,
        imageId: player.imageId,
        joinedAt: DateTime.now());
    memberRows[player.userId] = (partyId: partyId, member: member);
    memberEvents.add(EntityChange(ChangeType.create, member.copy()));
  }

  void removeMember(String userId) {
    final row = memberRows.remove(userId);
    if (row == null) return;
    memberEvents.add(EntityChange(ChangeType.delete, row.member.copy()));
  }

  void _leave(String userId) {
    final left = {
      for (final p in parties.values)
        if (p.hostId == userId) p,
      if (parties[memberRows[userId]?.partyId] case final p?) p,
    };
    removeMember(userId);
    for (final p in left) {
      final others = membersOf(p.partyId);
      if (others.isEmpty || (p.hostId == userId && !p.isStarted)) {
        parties.remove(p.partyId);
        partyEvents.add(EntityChange(ChangeType.delete, copyParty(p)));
        for (final m in others) {
          removeMember(m.userId);
        }
      } else if (p.hostId == userId) {
        p
          ..hostId = others.first.userId
          ..hostName = others.first.username;
        _changed(p);
      }
    }
  }
}

class FakePartyRepository implements PartyRepository {
  FakePartyRepository(this.backend, this.userId);

  final FakePartyBackend backend;
  final String userId;

  @override
  Future<String?> findHostedPartyId(String hostId) async {
    for (final p in backend.parties.values) {
      if (p.hostId == hostId) return p.partyId;
    }
    return null;
  }

  @override
  Future<String> createParty(PartyPlayer host, PartySettings settings) async {
    backend._leave(userId);
    final id = 'party${backend._ids++}';
    backend.parties[id] = Party(
      partyId: id,
      partyCode: 'abcde${backend._ids}',
      partyName: settings.name,
      hostId: userId,
      hostName: host.username,
      maxMembers: settings.maxMembers,
      difficulty: settings.difficulty,
      totalRounds: settings.totalRounds,
      isPublic: settings.isPublic,
    );
    backend._addMember(id, host);
    return id;
  }

  @override
  Future<({JoinStatus status, String? partyId})> joinParty(
      String code, PartyPlayer player) async {
    final wanted = code.replaceAll(' ', '').toLowerCase();
    for (final p in backend.parties.values) {
      if (p.partyCode != wanted) continue;
      if (p.isStarted) return (status: JoinStatus.started, partyId: null);
      if (backend.membersOf(p.partyId).length >= p.maxMembers) {
        return (status: JoinStatus.full, partyId: null);
      }
      backend._leave(userId);
      backend._addMember(p.partyId, player);
      return (status: JoinStatus.joined, partyId: p.partyId);
    }
    return (status: JoinStatus.notFound, partyId: null);
  }

  @override
  Future<void> leaveParty() async => backend._leave(userId);

  @override
  Future<void> kickMember(String userId) async => backend.removeMember(userId);

  @override
  Future<Party> getParty(String partyId) async {
    final p = backend.parties[partyId];
    if (p == null) throw const NotFoundFailure();
    return backend.copyParty(p);
  }

  @override
  Future<List<PartyMember>> getMembers(String partyId) async {
    backend.onGetMembers?.call(backend.getMembersCalls++);
    backend._mayFail('getMembers');
    return backend.membersOf(partyId);
  }

  @override
  Future<void> setMemberReady(String userId, bool isReady) async {
    final member = backend.memberRows[userId]!.member..isReady = isReady;
    backend.memberEvents.add(EntityChange(ChangeType.update, member.copy()));
  }

  @override
  Future<void> startGame(String partyId) async {
    final party = backend.parties[partyId]!;
    final correct = backend.nextCorrect ?? List.filled(party.totalRounds, 0);
    backend._correct[partyId] = correct;
    for (final m in backend.membersOf(partyId)) {
      backend._answers[m.userId] = List.filled(correct.length, null);
      backend.memberRows[m.userId]!.member
        ..score = 0
        ..correctAnswers = 0
        ..totalAnswers = 0
        ..isSubmit = false;
    }
    party
      ..isStarted = true
      ..gameId = 'game${backend._ids++}'
      ..startedAt = DateTime.now();
    backend._changed(party);
  }

  @override
  Future<void> reopenParty(String partyId) async =>
      backend._changed(backend.parties[partyId]!..isStarted = false);

  @override
  Future<List<PartyQuizQuestion>> getQuizzes(String partyId) async {
    backend._mayFail('getQuizzes');
    return [
      for (var i = 0; i < (backend._correct[partyId]?.length ?? 0); i++)
        PartyQuizQuestion(
            question: 'Question ${i + 1}',
            options: const ['Option A', 'Option B', 'Option C', 'Option D'],
            category: 'Topic'),
    ];
  }

  List<int> _game(String gameId) {
    final party = backend.parties[backend.memberRows[userId]?.partyId];
    if (party == null || party.gameId != gameId) throw const ServerFailure();
    return backend._correct[party.partyId]!;
  }

  @override
  Future<int> answerQuestion(String gameId, int round, int? answer) async {
    backend._mayFail('answerQuestion');
    final correct = _game(gameId);
    backend._answers[userId]![round - 1] ??= answer ?? -1;
    return correct[round - 1];
  }

  @override
  Future<GameResult> finishGame(String gameId, List<int?> answers) async {
    backend._mayFail('finishGame');
    final correct = _game(gameId);
    final saved = backend._answers[userId]!;
    var right = 0;
    for (var i = 0; i < correct.length; i++) {
      saved[i] ??= answers[i] ?? -1;
      if (saved[i] == correct[i]) right++;
    }
    final member = backend.memberRows[userId]!.member
      ..score = right * 10
      ..correctAnswers = right
      ..totalAnswers = correct.length
      ..isSubmit = true;
    backend.memberEvents.add(EntityChange(ChangeType.update, member.copy()));
    return (
      score: right * 10,
      correctAnswers: right,
      totalAnswers: correct.length
    );
  }

  @override
  Future<void> saveHistory(Party party, List<PartyMember> rankedMembers) async {
    backend._mayFail('saveHistory');
    backend.history.add(rankedMembers);
  }

  @override
  Future<List<Party>> getPublicParties({required String excludeHostId}) async =>
      [
        for (final p in backend.parties.values)
          if (p.isPublic && p.hostId != excludeHostId) backend.copyParty(p)
      ];

  @override
  Stream<EntityChange<Party>> watchPublicParties(
          {required String excludeHostId}) =>
      backend.partyEvents.stream;

  @override
  Stream<EntityChange<Party>> watchParty(String partyId) =>
      backend.partyEvents.stream.where((e) => e.entity.partyId == partyId);

  @override
  Stream<EntityChange<PartyMember>> watchMembers(String partyId) =>
      backend.memberEvents.stream;
}
