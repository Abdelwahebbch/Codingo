import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/usecases/classes_usecases.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';

import '../../helpers/fake_classes.dart';
import '../../helpers/fake_party_repository.dart';
import '../../helpers/ui_harness.dart';
import '../party/party_provider_test.dart' show hostUser, providerFor;

const _solved = AnswerResult(isCorrect: true, xp: 100);

void main() {
  late AuthProvider auth;
  late FakeClassesRepository server;
  late FakePendingAnswers phone;
  late FakeNotifications notifications;
  late List<int> xp;

  setUp(() async {
    auth = (await providerFor(FakePartyBackend(), hostUser)).authProvider;
    server = FakeClassesRepository()
      ..ids = ['k1']
      ..missions = [classMission('m1'), classMission('m2')];
    phone = FakePendingAnswers();
    notifications = FakeNotifications();
    xp = [];
  });

  Future<ClassesProvider> start() async {
    final provider = testClassesProvider(auth,
        classes: server,
        pending: phone,
        notifications: notifications,
        onXpEarned: xp.add);
    await pumpEventQueue();
    return provider;
  }

  test('follows classes and missions live', () async {
    final provider = await start();
    addTearDown(provider.dispose);
    expect(provider.classes.single.info!.name, 'Python on Saturday');
    expect(provider.openMissions, 2);

    server.missions = [
      classMission('m1', solvedAt: DateTime(2027)),
      classMission('m2'),
      classMission('m3'),
    ];
    server.push();
    await pumpEventQueue();
    expect(provider.classById('k1')!.finished, 1);
    expect(provider.openMissions, 2);

    await provider.leave('k1');
    await pumpEventQueue();
    expect(provider.classes, isEmpty);
    expect(provider.isLoaded, isTrue);
  });

  test('offline is not the same as having no class', () async {
    server.ids = null;
    final provider = await start();
    addTearDown(provider.dispose);
    expect((provider.isLoaded, provider.isOffline), (false, true));
    server.ids = [];
    server.push();
    await pumpEventQueue();
    expect((provider.isLoaded, provider.isOffline), (true, false));
  });

  test('an answer without connection is kept and sent again as the same one',
      () async {
    server.onAnswer = (_) async => throw const NetworkFailure();
    final provider = await start();
    addTearDown(provider.dispose);
    final picked = ['3'];
    await provider.submit(classMission('m1'), picked, 12);
    picked.add('4');
    expect(provider.unsentBecause('m1'), isA<NetworkFailure>());
    expect(phone.stored[hostUser.id]!.keys, ['m1']);
    // Another answer cannot take its place meanwhile.
    await provider.submit(classMission('m1'), '4', 3);
    expect(server.sent, hasLength(1));

    server.onAnswer = (_) async => _solved;
    provider.onResumed();
    await pumpEventQueue();
    expect(server.sent.map((a) => a.attemptId).toSet(), hasLength(1));
    expect(server.sent.last.answer, ['3']);
    expect(server.sent.last.activeSeconds, 12);
    expect(provider.unsentAnswer('m1'), isNull);
    expect(phone.stored[hostUser.id], isEmpty);
    expect(xp, [100]);
    expect(provider.takeOutcome('m1'), isA<AnswerGraded>());
    expect(provider.takeOutcome('m1'), isNull, reason: 'shown once');
  });

  test('an answer survives a restart and signing out', () async {
    // The phone dies before the server answers.
    server.onAnswer = (_) => Completer<AnswerResult>().future;
    final first = await start();
    unawaited(first.submit(classMission('m1'), '3', 1));
    await pumpEventQueue();
    first.dispose();

    server.onAnswer = (_) async => throw const NetworkFailure();
    final second = await start();
    addTearDown(second.dispose);
    expect(second.unsentAnswers.single.answer, '3');

    await auth.signOut();
    await pumpEventQueue();
    expect(second.unsentAnswers, isEmpty);
    expect(notifications.forgotten, greaterThan(0));

    server.onAnswer = (_) async => _solved;
    await auth.signIn(email: '', password: '');
    await pumpEventQueue();
    expect(server.sent.map((a) => a.attemptId).toSet(), hasLength(1));
    expect(phone.stored[hostUser.id], isEmpty);
  });

  test('an answer the server will never take is not kept', () async {
    server.onAnswer = (_) async => throw const RefusedFailure('alreadySolved');
    final provider = await start();
    addTearDown(provider.dispose);
    await provider.submit(classMission('m1'), '3', 1);
    expect(provider.unsentAnswer('m1'), isNull);
    expect(provider.takeOutcome('m1'), isA<AnswerRefused>());
  });

  test('a daily AI limit keeps the answer, and it is not sent on its own',
      () async {
    server.onAnswer = (_) async => throw const RefusedFailure('aiLimit');
    final provider = await start();
    addTearDown(provider.dispose);
    await provider.submit(classMission('m1'), 'code', 1);
    await provider.sendWaiting();
    expect(server.sent, hasLength(1));
    server.onAnswer = (_) async => _solved;
    await provider.resend('m1');
    expect(provider.unsentAnswer('m1'), isNull);

    server.onAnswer = (_) async => throw const RefusedFailure('aiLimit');
    await provider.submit(classMission('m2'), 'code', 1);
    await provider.discard('m2');
    expect(provider.unsentAnswer('m2'), isNull);
    expect(phone.stored[hostUser.id], isEmpty);
  });

  testWidgets('a class ends when the teacher removes the student',
      (tester) async {
    final provider = testClassesProvider(auth, classes: server);
    await tester.pump();
    expect(provider.classes, hasLength(1));
    server.refuseMissions();
    await tester.pump();
    expect(provider.classes, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(provider.classes, isEmpty);
    provider.dispose();
  });

  testWidgets('it tries again by itself, less and less often', (tester) async {
    server.onAnswer = (_) async => throw const NetworkFailure();
    final provider = testClassesProvider(auth, classes: server, pending: phone);
    await tester.pump();
    await provider.submit(classMission('m1'), '3', 1);
    await tester.pump(const Duration(seconds: 10));
    expect(server.sent, hasLength(2));
    await tester.pump(const Duration(seconds: 10));
    expect(server.sent, hasLength(2));
    await tester.pump(const Duration(seconds: 10));
    expect(server.sent, hasLength(3));
    provider.dispose();
    await tester.pump(const Duration(minutes: 10));
    expect(server.sent, hasLength(3));
  });

  test('a link waits until someone takes it', () async {
    final provider = await start();
    addTearDown(provider.dispose);
    provider.openLink(Uri.parse('codingo://other/K7PM4QX'));
    expect(provider.isJoiningByLink, isFalse);
    provider.openLink(Uri.parse('codingo://join/k7pm4qx'));
    expect(provider.isJoiningByLink, isTrue);
    expect((provider.takeDestination()! as JoinDestination).code, 'K7PM4QX');
    expect(provider.takeDestination(), isNull);
  });
}
