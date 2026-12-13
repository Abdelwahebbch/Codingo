// Runs the app's data layer against the local Firebase emulators:
//
//   node functions/test/fake_gemini.js
//   firebase emulators:start --only auth,firestore,functions,storage
//   flutter test integration_test --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/network/firebase_setup.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/features/party/domain/repositories/party_repository.dart';
import 'package:pfe_test/features/party/domain/usecases/party_usecases.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';
import 'package:pfe_test/features/settings/domain/repositories/feedback_repository.dart';
import 'package:pfe_test/injection_container.dart';

const _host = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (_host.isEmpty) {
    throw StateError('These tests need FIREBASE_EMULATOR_HOST');
  }

  final run = DateTime.now().millisecondsSinceEpoch;
  String email(String name) => '$name-$run@example.com';
  late AuthRepository auth;
  late String adaId;

  Future<PartyPlayer> signIn(String name) async {
    await auth.signIn(email: email(name), password: 'secret-123');
    final user = (await auth.getCurrentUser())!;
    return PartyPlayer(userId: user.id, username: user.name, imageId: '');
  }

  Future<UserSession> loadSession() async {
    final user = (await auth.getCurrentUser())!;
    return sl<LoadUserSession>()(LoadUserSessionParams(
        userId: user.id, username: user.name, email: user.email));
  }

  setUpAll(() async {
    await initFirebase();
    initDependencies();
    auth = sl();
    await FirebaseAuth.instance.signOut();
    await sl<CacheManager>().clear();
  });

  testWidgets('accounts', (_) async {
    expect(await auth.getCurrentUser(), isNull);
    await auth.signUp(email: email('bob'), password: 'secret-123', name: 'Bob');
    await auth.signOut();
    await auth.signUp(email: email('ada'), password: 'secret-123', name: 'Ada');
    final user = (await auth.getCurrentUser())!;
    expect(user.name, 'Ada');
    adaId = user.id;

    await expectLater(
        auth.signUp(email: email('ada'), password: 'secret-123', name: 'X'),
        throwsA(isA<ConflictFailure>()));
    await auth.signOut();
    await expectLater(auth.signIn(email: email('ada'), password: 'wrong-123'),
        throwsA(isA<UnauthorizedFailure>()));
    await signIn('ada');
  });

  testWidgets('first login, onboarding and first missions', (_) async {
    expect((await loadSession()).isFirstLogin, isTrue);
    expect((await loadSession()).isFirstLogin, isTrue, reason: 'no goals yet');

    await sl<ProfileRepository>().updateProgrammingLanguage(adaId, 'Dart');
    final missions = await sl<CompleteOnboarding>()(CompleteOnboardingParams(
      userId: adaId,
      username: 'Ada',
      answers: const {'journey': 'Self-Taught Explorer'},
      language: 'Dart',
    ));
    expect(missions.map((m) => m.type).toSet(), hasLength(5));

    final session = await loadSession();
    expect(session.isFirstLogin, isFalse);
    expect(session.progress.progLanguage, 'Dart');
    expect(session.progress.rate, 1.0);
    expect(session.progress.missions, hasLength(5));
    expect(session.progress.rank, greaterThanOrEqualTo(1));
  });

  testWidgets('mission progress and AI tutoring', (_) async {
    final repo = sl<MissionRepository>();
    final user = (await loadSession()).progress;
    final mission =
        user.missions.firstWhere((m) => m.type == MissionType.debug);
    await repo.markCompleted(mission.id, rate: 0.9, solution: 'print()');
    await repo.updateConversation(
        mission.id, const [ChatMessage(role: 'user', message: 'hi')]);

    await sl<CacheManager>().fresh(() async {
      final saved = (await repo.getDailyMissions(adaId))
          .firstWhere((m) => m.id == mission.id);
      expect(saved.isCompleted, isTrue);
      expect(saved.conversation.single.message, 'hi');
    });

    final tutor = sl<TutorRepository>();
    expect(await tutor.askTutor(user: user, mission: mission, question: 'Why?'),
        isNotEmpty);
    expect(
        await tutor.reviewAnswer(user: user, mission: mission, answer: 'x = 1'),
        isTrue);
    expect(await tutor.reviewAnswer(user: user, mission: mission, answer: ' '),
        isFalse);
  });

  testWidgets('learning path', (_) async {
    final repo = sl<LearningPathRepository>();
    // loadSession above already asked for one in the background.
    await repo.requestGeneration(
        language: 'Dart', goals: const {'journey': 'Self-Taught Explorer'});
    for (var i = 0;; i++) {
      try {
        await repo.getLearningPath(adaId);
        break;
      } on NotFoundFailure {
        if (i == 20) rethrow;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    final path = await repo.getLearningPath(adaId);
    expect(path.milestones.map((m) => m.order), [1, 2, 3]);
    expect(path.concepts, hasLength(6));
    expect(path.concepts.first.relatedMissionss, isNotEmpty);

    final mission = path.concepts.first.relatedMissionss.first;
    mission.isCompleted = true;
    await repo.saveMission(mission);
    await repo.saveLearningPath(path);

    final before = path.concepts.first.relatedMissionsIds.length;
    await repo.requestConceptMissions(path.concepts.first.id);
    final updated = await repo.getLearningPath(adaId);
    expect(
        updated.concepts.first.relatedMissionsIds.length, greaterThan(before));
    expect(updated.missions.firstWhere((m) => m.id == mission.id).isCompleted,
        isTrue);
  });

  testWidgets('avatar and feedback', (_) async {
    final image = File('${Directory.systemTemp.path}/avatar.png');
    await image.writeAsBytes(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
        'hgGAWjR9awAAAABJRU5ErkJggg=='));
    final url = await sl<ProfileRepository>().uploadAvatar(adaId, image.path);
    expect(Uri.parse(url).path, contains('avatars'));
    await sl<FeedbackRepository>()
        .sendFeedback(userId: adaId, username: 'Ada', feedback: 'Nice');
  });

  testWidgets('party with two players', (_) async {
    final repo = sl<PartyRepository>();

    Future<PartySession> load(String partyId, PartyPlayer player) =>
        sl<LoadParty>()(
            LoadPartyParams(partyId: partyId, userId: player.userId));

    var ada = await signIn('ada');
    final hosted = (await sl<CreateParty>()(CreatePartyParams(
      host: ada,
      settings: const PartySettings(
        name: 'Quiz night',
        maxMembers: 4,
        difficulty: 'beginner',
        totalRounds: 3,
        isPublic: true,
      ),
    )))
        .party;
    final partyId = hosted.partyId;
    await expectLater(
        repo
            .getPublicParties(excludeHostId: ada.userId)
            .then((parties) => parties.where((p) => p.partyId == partyId)),
        completion(isEmpty));
    await repo.setMemberReady(ada.userId, true);
    // A game needs two players.
    await expectLater(repo.startGame(partyId), throwsA(isA<ServerFailure>()));

    // Bob joins by code, in any case.
    var bob = await signIn('bob');
    final listed = await repo.getPublicParties(excludeHostId: bob.userId);
    expect(listed.map((p) => p.partyId), contains(partyId));
    final joined = await sl<JoinParty>()(
        JoinPartyParams(code: hosted.partyCode.toUpperCase(), player: bob));
    expect(joined, isA<PartyJoined>());

    final changes = <String>[];
    final members = repo.watchMembers(partyId).listen((c) =>
        changes.add('${c.type.name} ${c.entity.username} ${c.entity.isReady}'));
    final parties = repo
        .watchParty(partyId)
        .listen((c) => changes.add('${c.type.name} party'));
    await Future<void>.delayed(const Duration(seconds: 2));
    await repo.setMemberReady(bob.userId, true);
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(changes,
        containsAll(['create Ada true', 'create Bob false', 'create party']));
    expect(changes, contains('update Bob true'));
    // Bob may neither start nor restart the game.
    await expectLater(
        repo.startGame(partyId), throwsA(isA<UnauthorizedFailure>()));
    await expectLater(
        repo.reopenParty(partyId), throwsA(isA<UnauthorizedFailure>()));
    await members.cancel();
    await parties.cancel();

    // Ada starts and plays. The fake AI always makes option 0 correct.
    ada = await signIn('ada');
    await repo.startGame(partyId);
    expect(await repo.getQuizzes(partyId), hasLength(3));
    var session = await load(partyId, ada);
    final gameId = session.party.gameId;
    expect(session.party.isStarted, isTrue);
    expect(await repo.answerQuestion(gameId, 1, 0), 0);
    expect(await repo.answerQuestion(gameId, 2, null), 0);
    expect(await repo.finishGame(gameId, [0, null, 0]),
        (score: 20, correctAnswers: 2, totalAnswers: 3));
    session = await load(partyId, ada);
    expect(session.self.score, 20);
    await repo.saveHistory(session.party, session.party.members);

    // Once the game has started, another player replaces a host who leaves.
    await sl<LeaveParty>()(const NoParams());
    bob = await signIn('bob');
    session = await load(partyId, bob);
    expect(session.party.hostId, bob.userId);
    expect(session.party.members, hasLength(1));

    // In the lobby, the host leaving closes the party.
    await repo.reopenParty(partyId);
    await sl<LeaveParty>()(const NoParams());
    await expectLater(repo.getParty(partyId), throwsA(isA<NotFoundFailure>()));
    expect(await repo.getMembers(partyId), isEmpty);
    // A cloud function removes the questions.
    for (var i = 0; i < 30; i++) {
      if ((await repo.getQuizzes(partyId)).isEmpty) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    fail('The questions of the closed party were not removed');
  });

  testWidgets('forgotten password', (_) async {
    await auth.sendPasswordReset(email('bob'));
    await auth.sendPasswordReset('nobody-$run@example.com');

    // The emulator lists the emails instead of sending them.
    final project = Firebase.app().options.projectId;
    final client = HttpClient();
    final request = await client.getUrl(
        Uri.parse('http://$_host:9099/emulator/v1/projects/$project/oobCodes'));
    final body = await (await request.close()).transform(utf8.decoder).join();
    client.close();
    final codes = (jsonDecode(body)['oobCodes'] as List)
        .where((c) => c['requestType'] == 'PASSWORD_RESET')
        .where((c) => (c['email'] as String).contains('$run'))
        .toList();
    expect(codes.map((c) => c['email']), [email('bob')]);

    await FirebaseAuth.instance.confirmPasswordReset(
        code: codes.single['oobCode'], newPassword: 'changed-123');
    await expectLater(signIn('bob'), throwsA(isA<UnauthorizedFailure>()));
    await auth.signIn(email: email('bob'), password: 'changed-123');
  });

  testWidgets('account deletion', (_) async {
    await signIn('ada');
    await expectLater(auth.deleteAccount(password: 'wrong-123'),
        throwsA(isA<UnauthorizedFailure>()));
    expect(await auth.getCurrentUser(), isNotNull);

    await auth.deleteAccount(password: 'secret-123');
    expect(await auth.getCurrentUser(), isNull);
    await expectLater(signIn('ada'), throwsA(isA<UnauthorizedFailure>()));

    // The same address starts again from nothing.
    await auth.signUp(email: email('ada'), password: 'secret-123', name: 'Ada');
    expect((await auth.getCurrentUser())!.id, isNot(adaId));
    expect((await loadSession()).isFirstLogin, isTrue);
  });

  testWidgets('signing out leaves nothing behind', (_) async {
    await auth.signOut();
    expect(await auth.getCurrentUser(), isNull);
    await expectLater(
        sl<ProfileRepository>()
            .getProfile(userId: adaId, username: '', email: ''),
        throwsA(isA<UnauthorizedFailure>()));
  });
}
