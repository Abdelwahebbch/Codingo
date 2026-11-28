import 'dart:async';

import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';

/// In-memory backend: parties by id, member rows by user id (a user can be
/// in one party at a time, like the real `party_member` table).
class FakePartyRepository implements PartyRepository {
  final parties = <String, Party>{};
  final memberRows = <String, ({String partyId, PartyMember member})>{};
  final quizzes = <String, List<PartyQuizQuestion>>{};
  final history = <List<PartyMember>>[];
  final removedMembers = <String>[];
  int _ids = 0;

  /// Optional hook to change rows between polls in tests.
  void Function(int call)? onGetMembers;
  int getMembersCalls = 0;

  final partyEvents = StreamController<EntityChange<Party>>.broadcast();
  final memberEvents = StreamController<EntityChange<PartyMember>>.broadcast();

  PartyMember _copy(PartyMember m) => PartyMember(
        userId: m.userId,
        username: m.username,
        imageId: m.imageId,
        joinedAt: m.joinedAt,
        score: m.score,
        correctAnswers: m.correctAnswers,
        totalAnswers: m.totalAnswers,
        isReady: m.isReady,
        isSubmit: m.isSubmit,
      );

  Party _copyParty(Party p) => Party(
        partyId: p.partyId,
        partyCode: p.partyCode,
        partyName: p.partyName,
        hostId: p.hostId,
        hostName: p.hostName,
        maxMembers: p.maxMembers,
        difficulty: p.difficulty,
        gameMode: p.gameMode,
        totalRounds: p.totalRounds,
        isStarted: p.isStarted,
        isPublic: p.isPublic,
      );

  /// Seeds a member row directly, as if another device had joined.
  void seedMember(String partyId, PartyMember member) =>
      memberRows[member.userId] = (partyId: partyId, member: _copy(member));

  @override
  String newPartyId() => 'party${(_ids++).toString().padLeft(15, '0')}abcdef';

  @override
  Future<String?> findHostedPartyId(String hostId) async {
    for (final p in parties.values) {
      if (p.hostId == hostId) return p.partyId;
    }
    return null;
  }

  @override
  Future<void> createParty(Party party) async =>
      parties[party.partyId] = _copyParty(party);

  @override
  Future<Party> getParty(String partyId) async {
    final p = parties[partyId];
    if (p == null) throw const NotFoundFailure();
    return _copyParty(p);
  }

  @override
  Future<Party?> findPartyByCode(String code) async {
    for (final p in parties.values) {
      if (p.partyCode == code) return _copyParty(p);
    }
    return null;
  }

  @override
  Future<List<PartyMember>> getMembers(String partyId) async {
    onGetMembers?.call(getMembersCalls++);
    return [
      for (final row in memberRows.values)
        if (row.partyId == partyId) _copy(row.member)
    ];
  }

  @override
  Future<PartyMember> getMember(String userId) async {
    final row = memberRows[userId];
    if (row == null) throw const NotFoundFailure();
    return _copy(row.member);
  }

  @override
  Future<void> addMember(String partyId, PartyMember member,
      {bool includeSubmitFlag = true}) async {
    if (memberRows.containsKey(member.userId)) throw const ConflictFailure();
    seedMember(partyId, member);
  }

  @override
  Future<void> removeMember(String userId) async {
    if (memberRows.remove(userId) == null) throw const NotFoundFailure();
    removedMembers.add(userId);
  }

  @override
  Future<void> deleteParty(String partyId) async {
    if (parties.remove(partyId) == null) throw const NotFoundFailure();
  }

  @override
  Future<void> setStarted(String partyId, bool isStarted) async =>
      parties[partyId]!.isStarted = isStarted;

  @override
  Future<void> setMemberReady(String userId, bool isReady) async =>
      memberRows[userId]!.member.isReady = isReady;

  @override
  Future<void> submitResults(PartyMember member) async {
    memberRows[member.userId]!.member
      ..score = member.score
      ..correctAnswers = member.correctAnswers
      ..totalAnswers = member.totalAnswers
      ..isSubmit = true;
  }

  @override
  Future<void> resetResults(String userId) async {
    memberRows[userId]!.member
      ..score = 0
      ..correctAnswers = 0
      ..totalAnswers = 0
      ..isSubmit = false;
  }

  @override
  Future<List<PartyQuizQuestion>> getQuizzes(String partyId) async =>
      quizzes[partyId] ?? [];

  @override
  Future<void> requestQuizzes(Party party, String difficulty) async {
    quizzes[party.partyId] = [
      for (var i = 0; i < party.totalRounds; i++)
        PartyQuizQuestion(
            question: 'Q$i', options: ['a', 'b'], correct: 0, category: 'c'),
    ];
  }

  @override
<<<<<<< HEAD
  Future<void> saveHistory(
          Party party, List<PartyMember> rankedMembers) async =>
=======
  Future<void> saveHistory(Party party, List<PartyMember> rankedMembers) async =>
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      history.add(rankedMembers);

  @override
  Future<List<Party>> getPublicParties({required String excludeHostId}) async =>
      [
        for (final p in parties.values)
          if (p.isPublic && p.hostId != excludeHostId) _copyParty(p)
      ];

  @override
  Stream<EntityChange<Party>> watchPublicParties(
          {required String excludeHostId}) =>
      partyEvents.stream;

  @override
  Stream<EntityChange<Party>> watchParty(String partyId) =>
      partyEvents.stream.where((e) => e.entity.partyId == partyId);

  @override
  Stream<EntityChange<PartyMember>> watchMembers(String partyId) =>
      memberEvents.stream;
}
