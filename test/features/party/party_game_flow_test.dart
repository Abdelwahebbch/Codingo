import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/party/presentation/screens/party_lobby_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_quiz_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_results_screen.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_party_repository.dart';
import '../../helpers/ui_harness.dart';
import 'party_provider_test.dart' show guestUser, hostUser, providerFor;

/// The guest's screens, while the host plays on another device.
void main() {
  setUpAll(registerLocalUseCases);
  late FakePartyBackend backend;
  late PartyProvider host;
  late PartyProvider guest;

  Future<void> openLobby(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    const poll = Duration(seconds: 2);
    backend = FakePartyBackend();
    host = await providerFor(backend, hostUser, pollInterval: poll);
    guest = await providerFor(backend, guestUser,
        pollInterval: poll, resultsTimeout: const Duration(seconds: 90));
    await host.createParty(
        name: 'Quiz night',
        maxMembers: 4,
        difficulty: 'beginner',
        totalRounds: 2,
        isPublic: true);
    await guest.joinParty(host.party.partyCode);

    final auth = guest.authProvider;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<ProgressProvider>(
            create: (_) => testProgressProvider(auth)),
        ChangeNotifierProvider(create: (_) => testClassesProvider(auth)),
        ChangeNotifierProvider.value(value: guest),
      ],
      child: MaterialApp(
          theme: AppTheme.darkTheme, home: const PartyLobbyScreen()),
    ));
    await settle(tester);
  }

  /// Starts a game, and plays the host's part with [correct] right answers.
  Future<void> start(WidgetTester tester, {int correct = 0}) async {
    await host.startParty();
    host.updateParty(backend.parties[host.party.partyId]!);
    host.beginGame(2);
    for (var round = 1; round <= 2; round++) {
      await host.answer(round, round <= correct ? 0 : 1);
    }
    await tester.pump();
    await settle(tester, seconds: 1);
  }

  Future<void> seconds(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('a whole game, ending in a shared win', (tester) async {
    await openLobby(tester);
    await start(tester, correct: 1);
    await host.finishGame();
    expect(find.text('Round 1 of 2'), findsOneWidget);

    await tester.tap(find.text('Option A'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
        find.text('Answer locked in. Waiting for the timer…'), findsOneWidget);
    await seconds(tester, 30);
    expect(find.text('Correct! +10 points'), findsOneWidget);
    await seconds(tester, 3);
    expect(find.text('Round 2 of 2'), findsOneWidget);
    await seconds(tester, 31); // no answer
    expect(find.text('Next question coming up…'), findsOneWidget);
    await seconds(tester, 8);

    expect(find.byType(PartyResultsScreen), findsOneWidget);
    expect(find.text('You won! 🏆'), findsOneWidget);
    expect(find.text('Guest and Host share the crown'), findsOneWidget);
    expect(find.text('PLAY AGAIN'), findsNothing);

    // The host leaves: the results stay, and the guest can restart.
    await host.leaveLobby();
    await settle(tester);
    expect(find.byType(PartyResultsScreen), findsOneWidget);
    await tester.ensureVisible(find.text('PLAY AGAIN'));
    await tester.tap(find.text('PLAY AGAIN'));
    await settle(tester);
    expect(find.byType(PartyResultsScreen), findsNothing);
    expect(find.text('Party lobby'), findsOneWidget);
    expect(find.text('Hosted by Guest'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('coming back from the background joins the current round',
      (tester) async {
    // Timers stop in the background while the time goes on.
    var away = Duration.zero;
    await withClock(Clock(() => tester.binding.clock.now().add(away)),
        () async {
      await openLobby(tester);
      await start(tester);
    });
    expect(find.text('Round 1 of 2'), findsOneWidget);
    away = const Duration(seconds: 40);
    await seconds(tester, 1);
    expect(find.text('Round 2 of 2'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a lost connection does not cost the answer', (tester) async {
    await openLobby(tester);
    await start(tester);
    await host.finishGame();
    backend.failNext('answerQuestion');
    await tester.tap(find.text('Option A'));
    await seconds(tester, 30);
    expect(find.text('No connection. Your answer will count later.'),
        findsOneWidget);
    await seconds(tester, 45);
    expect(find.text('Guest takes the crown'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a guest who cannot load the questions can try again',
      (tester) async {
    await openLobby(tester);
    backend.failNext('getQuizzes', 3);
    await start(tester);
    await seconds(tester, 5);
    expect(find.byType(PartyQuizScreen), findsNothing);
    expect(find.text('Could not load the quiz. Check your connection.'),
        findsOneWidget);
    await tester.tap(find.text('TRY TO JOIN THE GAME AGAIN'));
    await settle(tester);
    expect(find.byType(PartyQuizScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('results that cannot be loaded can be tried again',
      (tester) async {
    await openLobby(tester);
    await start(tester);
    await host.finishGame();
    await tester.tap(find.text('Option A'));
    backend.failNext('getMembers', 1000000);
    await seconds(tester, 66 + 100);
    expect(find.text('Could not load the results'), findsOneWidget);

    backend.failNext('getMembers', 0);
    await tester.tap(find.text('TRY AGAIN'));
    await settle(tester);
    expect(find.text('Guest takes the crown'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a game that follows another while offline is joined',
      (tester) async {
    await openLobby(tester);
    await start(tester);
    final first = tester.state(find.byType(PartyQuizScreen));
    // Only the second start arrives.
    await start(tester);
    await settle(tester);
    expect(tester.state(find.byType(PartyQuizScreen)), isNot(same(first)));
    expect(find.text('Round 1 of 2'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the host closing the lobby sends guests home', (tester) async {
    await openLobby(tester);
    await host.leaveLobby();
    await settle(tester);
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.text('The owner just closed the party'), findsOneWidget);
    await unmount(tester);
  });
}
