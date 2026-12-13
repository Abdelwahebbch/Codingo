import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';
import 'package:pfe_test/features/auth/domain/usecases/auth_usecases.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

import '../../helpers/fake_party_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.user);
  final AppUser user;

  @override
  Future<AppUser?> getCurrentUser() async => user;
  @override
  Future<void> signIn(
      {required String email, required String password}) async {}
  @override
  Future<void> signUp(
      {required String email,
      required String password,
      required String name}) async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<void> sendPasswordReset(String email) async {}
  @override
  Future<void> deleteAccount({String? password}) async {}
}

Future<PartyProvider> providerFor(FakePartyBackend backend, AppUser user,
    {Duration resultsTimeout = const Duration(seconds: 5),
    Duration pollInterval = const Duration(milliseconds: 1)}) async {
  final authRepo = _FakeAuthRepository(user);
  final auth = AuthProvider(
    getCurrentUser: GetCurrentUser(authRepo),
    signIn: SignIn(authRepo),
    signUp: SignUp(authRepo),
    signInWithGoogle: SignInWithGoogle(authRepo),
    signOut: SignOut(authRepo),
    sendPasswordReset: SendPasswordReset(authRepo),
    deleteAccount: DeleteAccount(authRepo),
  );
  await auth.init();
  final progress = UserProgress(username: user.name, progLanguage: 'python')
    ..imageId = 'avatar-${user.id}';
  final repo = backend.as(user.id);
  final loadParty = LoadParty(repo);
  return PartyProvider(
    authProvider: auth,
    currentProgress: () => progress,
    findHostedParty: FindHostedParty(repo),
    createParty: CreateParty(repo, loadParty),
    loadParty: loadParty,
    leaveParty: LeaveParty(repo),
    joinParty: JoinParty(repo, loadParty),
    setMemberReady: SetMemberReady(repo),
    kickMember: KickMember(repo),
    startPartyGame: StartPartyGame(repo),
    reopenParty: ReopenParty(repo),
    getPartyQuizzes: GetPartyQuizzes(repo),
    answerPartyQuestion: AnswerPartyQuestion(repo),
    finishPartyGame: FinishPartyGame(repo),
    getPartyMembers: GetPartyMembers(repo),
    savePartyHistory: SavePartyHistory(repo),
    getPublicParties: GetPublicParties(repo),
    watchParties: WatchParties(repo),
    pollInterval: pollInterval,
    resultsTimeout: resultsTimeout,
  );
}

// The guest's id sorts before the host's, while the host's app lists the
// host first: the local member lists are in a different order.
const hostUser = AppUser(id: 'host-user-id', email: 'h@x.io', name: 'Host');
const guestUser = AppUser(id: 'guest-user-id', email: 'g@x.io', name: 'Guest');

void main() {
  late FakePartyBackend backend;
  late PartyProvider host;
  late PartyProvider guest;

  setUp(() async {
    backend = FakePartyBackend();
    host = await providerFor(backend, hostUser);
    guest = await providerFor(backend, guestUser);
  });

  Future<void> create(PartyProvider p) => p.createParty(
      name: ' Fun ',
      maxMembers: 4,
      difficulty: 'beginner',
      totalRounds: 2,
      isPublic: true);

  Future<void> createAndJoin() async {
    await create(host);
    expect(await guest.joinParty(host.party.partyCode), host.party.partyId);
  }

  PartyMember row(AppUser user) => backend.memberRows[user.id]!.member;

  test('party is unavailable before create or join', () {
    expect(host.hasParty, isFalse);
  });

  test('create uses the live avatar and a trimmed name', () async {
    await createAndJoin();
    expect(host.party.partyName, 'Fun');
    expect(host.isHost, isTrue);
    expect(guest.isHost, isFalse);
    expect(row(guestUser).imageId, 'avatar-${guestUser.id}');
  });

  test('join reports each failure as a message', () async {
    expect(await guest.joinParty('nope00'), 'Party not found');
    await createAndJoin();
    final other = await providerFor(
        backend, const AppUser(id: 'third-user', email: '', name: 'T'));
    backend.parties[host.party.partyId]!.isStarted = true;
    expect(
        await other.joinParty(host.party.partyCode), 'Party already Started');
    expect(other.hasParty, isFalse);
  });

  test('toggleReady updates locally and remotely, and reverts on failure',
      () async {
    await createAndJoin();
    await guest.toggleReady();
    expect(guest.partyMember.isReady, isTrue);
    expect(row(guestUser).isReady, isTrue);
    expect(
        guest.party.members.firstWhere((m) => m.userId == guestUser.id).isReady,
        isTrue);

    backend.memberRows.remove(guestUser.id); // the backend update will fail
    await expectLater(guest.toggleReady(), throwsA(anything));
    expect(guest.partyMember.isReady, isTrue);
  });

  test('realtime create events do not duplicate members', () async {
    await createAndJoin();
    final joined =
        guest.party.members.firstWhere((m) => m.userId == guestUser.id);
    host.addMember(joined);
    host.addMember(joined);
    expect(host.party.members.where((m) => m.userId == guestUser.id),
        hasLength(1));
  });

  test('refreshMembers picks up players the host has not seen yet', () async {
    await createAndJoin();
    expect(host.party.members, hasLength(1)); // host never saw the event
    await host.refreshMembers();
    expect(host.party.members.map((m) => m.userId),
        unorderedEquals([hostUser.id, guestUser.id]));
  });

  test('isLeaving is set while leaving voluntarily', () async {
    await createAndJoin();
    expect(guest.isLeaving, isFalse);
    await guest.leaveLobby();
    expect(guest.isLeaving, isTrue);
    expect(backend.memberRows.containsKey(guestUser.id), isFalse);
    // A new session clears it.
    await guest.joinParty(host.party.partyCode);
    expect(guest.isLeaving, isFalse);
  });

  test('joining another party leaves no party behind', () async {
    await createAndJoin();
    final other = await providerFor(
        backend, const AppUser(id: 'other-user-id', email: '', name: 'O'));
    await create(other);
    await host.joinParty(other.party.partyCode);
    expect(await host.checkExistingParty(), isEmpty);
    expect(backend.parties.keys, [other.party.partyId]);
  });

  test('watchMembers forwards realtime changes', () async {
    await createAndJoin();
    await Future<void>.delayed(Duration.zero);
    final events = <ChangeType>[];
    final sub = host.watchMembers().listen((e) => events.add(e.type));
    await guest.leaveLobby();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(events, [ChangeType.delete]);
  });

  group('game', () {
    setUp(() async {
      await createAndJoin();
      host.addMember(guest.partyMember.copy());
      for (final p in [host, guest]) {
        final sub = p.watchParty().listen((e) => p.updateParty(e.entity));
        addTearDown(sub.cancel);
      }
    });

    Future<void> start() async {
      await host.startParty();
      await Future<void>.delayed(Duration.zero);
      host.beginGame(2);
      guest.beginGame(2);
    }

    /// Option 0 is always correct.
    Future<void> play(PartyProvider p, {required int correct}) async {
      for (var round = 1; round <= 2; round++) {
        expect(await p.answer(round, round <= correct ? 0 : 1), 0);
      }
      await p.finishGame();
    }

    List<String> ids(List<PartyMember> members) =>
        members.map((m) => m.userId).toList();

    test('ranking after everyone submits', () async {
      await start();
      await play(host, correct: 1);
      await play(guest, correct: 2);
      await host.updateMembersDetails();

      expect(ids(host.ranking), [guestUser.id, hostUser.id]);
      expect(host.ranking.first.score, 20);
      expect(host.ranking.first.accuracy, 100);
      expect(ids(host.ranking.winners), [guestUser.id]);
      expect(host.party.startedAt, isNotNull);
      expect(host.party.endedAt, isNotNull);
    });

    test('a tie is shared, and looks the same for everyone', () async {
      await start();
      await play(host, correct: 1);
      await play(guest, correct: 1);
      await host.updateMembersDetails();
      await guest.updateMembersDetails();

      expect(ids(host.party.members), isNot(ids(guest.party.members)),
          reason: 'the local order differs');
      expect(ids(host.ranking), ids(guest.ranking));
      expect(ids(host.ranking.winners), [guestUser.id, hostUser.id]);
      expect(host.ranking.map(host.ranking.placeOf), [1, 1]);
    });

    test('nobody wins without a point', () async {
      await start();
      await play(host, correct: 0);
      await play(guest, correct: 0);
      await host.updateMembersDetails();
      expect(host.ranking, hasLength(2));
      expect(host.ranking.winners, isEmpty);
    });

    test('a failed poll is tried again', () async {
      await start();
      await play(host, correct: 2);
      await play(guest, correct: 1);
      backend.failNext('getMembers', 3);
      await host.updateMembersDetails();
      expect(host.ranking.map((m) => m.score), [20, 10]);
    });

    test('reports when the scores never arrive', () async {
      final offline = await providerFor(backend, hostUser,
          resultsTimeout: const Duration(milliseconds: 20));
      await offline.goToExistingParty(host.party.partyId);
      backend.failNext('getMembers', 1000000);
      await expectLater(
          offline.updateMembersDetails(), throwsA(isA<NetworkFailure>()));
      expect(offline.party.endedAt, isNull);
    });

    test('answers that did not arrive count at the end', () async {
      await start();
      backend.failNext('answerQuestion');
      await expectLater(guest.answer(1, 0), throwsA(isA<NetworkFailure>()));
      await guest.answer(2, 0);
      backend.failNext('finishGame', 2);
      await guest.finishGame();
      expect(guest.partyMember.score, 20);
      expect(row(guestUser).score, 20);

      backend.failNext('finishGame', 3);
      await expectLater(guest.finishGame(), throwsA(isA<NetworkFailure>()));
    });

    test('a replay starts from zero and waits for everyone again', () async {
      await start();
      await play(host, correct: 2);
      await play(guest, correct: 1);
      await host.updateMembersDetails();
      await host.partyPlayAgain();

      await start();
      expect(host.partyMember.score, 0);
      expect(row(guestUser).score, 0);
      await play(host, correct: 1);
      backend.getMembersCalls = 0;
      backend.onGetMembers = (call) {
        if (call == 2) row(guestUser).isSubmit = true;
      };
      await host.updateMembersDetails();
      expect(backend.getMembersCalls, 3, reason: 'waited for the guest');
      expect(host.ranking.map((m) => m.score), [10, 0]);
    });

    test('stops waiting after the timeout when a player disconnects', () async {
      final impatient = await providerFor(backend, hostUser,
          resultsTimeout: const Duration(milliseconds: 30));
      await impatient.goToExistingParty(host.party.partyId);
      await start(); // the guest never submits
      await impatient
          .updateMembersDetails()
          .timeout(const Duration(seconds: 2));
      expect(impatient.party.endedAt, isNotNull);
    });

    test('stopWaitingForResults ends the polling loop', () async {
      await start();
      final done = host.updateMembersDetails();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      host.stopWaitingForResults();
      await done.timeout(const Duration(seconds: 2));
    });

    test('players who left mid-game are not ranked', () async {
      await start();
      await play(host, correct: 1);
      await guest.leaveLobby();
      await host.updateMembersDetails();
      expect(ids(host.ranking), [hostUser.id]);
    });

    test('when the host leaves a game, the guest takes over', () async {
      await start();
      await play(host, correct: 1);
      await play(guest, correct: 2);
      await host.leaveLobby();
      await Future<void>.delayed(Duration.zero);
      expect(guest.isHost, isTrue);
      expect(guest.party.hostName, guestUser.name);
      await guest.updateMembersDetails();
      expect(guest.ranking.single.score, 20);
    });

    test('a hosted party reopens in the lobby once its game is over', () async {
      await start();
      await play(host, correct: 1);
      final reopened = await providerFor(backend, hostUser);
      final id = await reopened.checkExistingParty();
      expect(await reopened.goToExistingParty(id), isFalse,
          reason: 'the guest is still playing');
      expect(reopened.hasParty, isFalse);

      await play(guest, correct: 1);
      expect(await reopened.goToExistingParty(id), isTrue);
      expect(reopened.party.isStarted, isFalse);
      expect(backend.parties[id]!.isStarted, isFalse);
    });
  });
}
