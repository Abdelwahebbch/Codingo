import 'package:flutter_test/flutter_test.dart';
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
<<<<<<< HEAD
  Future<void> signIn(
      {required String email, required String password}) async {}
=======
  Future<void> signIn({required String email, required String password}) async {}
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  @override
  Future<void> signUp(
      {required String email,
      required String password,
      required String name}) async {}
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

Future<PartyProvider> providerFor(FakePartyRepository repo, AppUser user,
    {Duration resultsTimeout = const Duration(seconds: 5)}) async {
  final authRepo = _FakeAuthRepository(user);
  final auth = AuthProvider(
    getCurrentUser: GetCurrentUser(authRepo),
    signIn: SignIn(authRepo),
    signUp: SignUp(authRepo),
    signInWithGoogle: SignInWithGoogle(authRepo),
    signOut: SignOut(authRepo),
  );
  await auth.init();
  final progress = UserProgress(username: user.name, progLanguage: 'python')
    ..imageId = 'avatar-${user.id}';
  return PartyProvider(
    authProvider: auth,
    currentProgress: () => progress,
    findHostedParty: FindHostedParty(repo),
    createParty: CreateParty(repo),
    leaveCurrentMembership: LeaveCurrentMembership(repo),
    loadParty: LoadParty(repo),
    leaveParty: LeaveParty(repo, RemoveAllMembers(repo)),
    removeAllMembers: RemoveAllMembers(repo),
    joinParty: JoinParty(repo),
    setMemberReady: SetMemberReady(repo),
    setPartyStarted: SetPartyStarted(repo),
    kickMember: KickMember(repo),
    getPartyQuizzes: GetPartyQuizzes(repo),
    requestPartyQuizzes: RequestPartyQuizzes(repo),
    submitPartyResults: SubmitPartyResults(repo),
    resetPartyResults: ResetPartyResults(repo),
    getPartyMembers: GetPartyMembers(repo),
    savePartyHistory: SavePartyHistory(repo),
    getPublicParties: GetPublicParties(repo),
    watchParties: WatchParties(repo),
    pollInterval: const Duration(milliseconds: 1),
    resultsTimeout: resultsTimeout,
  );
}

const hostUser = AppUser(id: 'host-user-id', email: 'h@x.io', name: 'Host');
const guestUser = AppUser(id: 'guest-user-id', email: 'g@x.io', name: 'Guest');

void main() {
  late FakePartyRepository repo;
  late PartyProvider host;
  late PartyProvider guest;

  setUp(() async {
    repo = FakePartyRepository();
    host = await providerFor(repo, hostUser);
    guest = await providerFor(repo, guestUser);
  });

  Future<void> createAndJoin() async {
    await host.createParty(
        name: ' Fun ',
        maxMembers: 4,
        difficulty: 'beginner',
        gameMode: 'quiz',
        totalRounds: 2,
        isPublic: true);
    expect(await guest.joinParty(host.party.partyCode), host.party.partyId);
  }

  test('party is unavailable before create or join', () {
    expect(host.hasParty, isFalse);
  });

  test('create uses the live avatar and a trimmed name', () async {
    await createAndJoin();
    expect(host.party.partyName, 'Fun');
    expect(host.isHost, isTrue);
    expect(guest.isHost, isFalse);
<<<<<<< HEAD
    expect(repo.memberRows[guestUser.id]!.member.imageId,
        'avatar-${guestUser.id}');
=======
    expect(repo.memberRows[guestUser.id]!.member.imageId, 'avatar-${guestUser.id}');
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  });

  test('join reports each failure as a message', () async {
    expect(await guest.joinParty('nope00'), 'Party not found');
    await createAndJoin();
<<<<<<< HEAD
    final other = await providerFor(
        repo, const AppUser(id: 'third-user', email: '', name: 'T'));
    repo.parties[host.party.partyId]!.isStarted = true;
    expect(
        await other.joinParty(host.party.partyCode), 'Party already Started');
=======
    final other = await providerFor(repo, const AppUser(id: 'third-user', email: '', name: 'T'));
    repo.parties[host.party.partyId]!.isStarted = true;
    expect(await other.joinParty(host.party.partyCode), 'Party already Started');
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    expect(other.hasParty, isFalse);
  });

  test('toggleReady updates locally and remotely, and reverts on failure',
      () async {
    await createAndJoin();
    await guest.toggleReady();
    expect(guest.partyMember.isReady, isTrue);
    expect(repo.memberRows[guestUser.id]!.member.isReady, isTrue);
    expect(
        guest.party.members.firstWhere((m) => m.userId == guestUser.id).isReady,
        isTrue);

    repo.memberRows.remove(guestUser.id); // the backend update will fail
    await expectLater(guest.toggleReady(), throwsA(anything));
    expect(guest.partyMember.isReady, isTrue);
  });

  test('realtime create events do not duplicate members', () async {
    await createAndJoin();
<<<<<<< HEAD
    final joined =
        guest.party.members.firstWhere((m) => m.userId == guestUser.id);
    host.addMember(joined);
    host.addMember(joined);
    expect(host.party.members.where((m) => m.userId == guestUser.id),
        hasLength(1));
=======
    final joined = guest.party.members.firstWhere((m) => m.userId == guestUser.id);
    host.addMember(joined);
    host.addMember(joined);
    expect(host.party.members.where((m) => m.userId == guestUser.id), hasLength(1));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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
    await guest.leaveLobby(null);
    expect(guest.isLeaving, isTrue);
    expect(repo.memberRows.containsKey(guestUser.id), isFalse);
    // A new session clears it.
    await guest.joinParty(host.party.partyCode);
    expect(guest.isLeaving, isFalse);
  });

  group('game', () {
    setUp(() async {
      await createAndJoin();
      await host.refreshMembers();
      await guest.refreshMembers();
    });

    Future<void> playRound(PartyProvider p, {required int correct}) async {
      await p.beginGame();
      for (var i = 0; i < 2; i++) {
        p.recordAnswer(isCorrect: i < correct);
      }
      await p.submitAnswer();
    }

    test('ranking after everyone submits', () async {
      await playRound(host, correct: 1);
      await playRound(guest, correct: 2);
      await host.updateMembersDetails();

      expect(host.ranking.map((m) => m.userId), [guestUser.id, hostUser.id]);
      expect(host.ranking.first.score, 20);
      expect(host.ranking.first.accuracy, 100);
      expect(host.party.startedAt, isNotNull);
      expect(host.party.endedAt, isNotNull);
    });

    test('a replay starts from zero instead of the previous score', () async {
      await playRound(host, correct: 2);
      expect(host.partyMember.score, 20);
      await playRound(host, correct: 0);
      expect(host.partyMember.score, 0);
      expect(repo.memberRows[hostUser.id]!.member.score, 0);
    });

    test('a replay does not reuse last game\'s "submitted" flags', () async {
      await playRound(host, correct: 1);
      await playRound(guest, correct: 1);
      await host.updateMembersDetails();

      // Second game: the guest has reset but not submitted yet.
      await guest.beginGame();
      await playRound(host, correct: 2);
      repo.onGetMembers = (call) {
        if (call == 2) {
          repo.memberRows[guestUser.id]!.member
            ..score = 10
            ..isSubmit = true;
        }
      };
      repo.getMembersCalls = 0;
      await host.updateMembersDetails();
      expect(repo.getMembersCalls, 3, reason: 'waited for the guest');
      expect(host.ranking.map((m) => m.score), [20, 10]);
    });

<<<<<<< HEAD
    test('stops waiting after the timeout when a player disconnects', () async {
=======
    test('stops waiting after the timeout when a player disconnects',
        () async {
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      final impatient = await providerFor(repo, hostUser,
          resultsTimeout: const Duration(milliseconds: 30));
      await impatient.goToExistingParty(host.party.partyId);
      await playRound(impatient, correct: 1);
      await guest.beginGame(); // never submits

<<<<<<< HEAD
      await impatient
          .updateMembersDetails()
          .timeout(const Duration(seconds: 2));
=======
      await impatient.updateMembersDetails().timeout(const Duration(seconds: 2));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      expect(impatient.ranking.first.userId, hostUser.id);
    });

    test('stopWaitingForResults ends the polling loop', () async {
      final slow = await providerFor(repo, hostUser,
          resultsTimeout: const Duration(minutes: 5));
      await slow.goToExistingParty(host.party.partyId);
      await guest.beginGame();
      final done = slow.updateMembersDetails();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      slow.stopWaitingForResults();
      await done.timeout(const Duration(seconds: 2));
    });

    test('players who left mid-game are not ranked', () async {
      await playRound(host, correct: 1);
      await guest.leaveLobby(null);
      await host.updateMembersDetails();
      expect(host.ranking.map((m) => m.userId), [hostUser.id]);
    });
  });

  test('watchMembers forwards realtime changes', () async {
    await createAndJoin();
    final events = <ChangeType>[];
    final sub = host.watchMembers().listen((e) => events.add(e.type));
<<<<<<< HEAD
    repo.memberEvents.add(EntityChange(
        ChangeType.delete,
        PartyMember(
            userId: guestUser.id,
            username: '',
            imageId: '',
            joinedAt: DateTime(2026))));
=======
    repo.memberEvents.add(EntityChange(ChangeType.delete,
        PartyMember(userId: guestUser.id, username: '', imageId: '', joinedAt: DateTime(2026))));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(events, [ChangeType.delete]);
  });
}
