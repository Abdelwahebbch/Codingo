import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/auth/presentation/screens/signup_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/party/presentation/screens/party_lobby_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_quiz_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_results_screen.dart';
import 'package:pfe_test/features/profile/presentation/screens/profile_screen.dart';
import 'package:pfe_test/features/profile/presentation/widgets/badge_unlocked_toast.dart';
import 'package:pfe_test/features/splash/presentation/screens/splash_screen.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_party_repository.dart';
import '../helpers/ui_harness.dart';
import 'party/party_provider_test.dart' show providerFor, hostUser;

void main() {
  setUpAll(registerLocalUseCases);
  late PartyProvider party;
  late FakePartyBackend backend;

  setUp(() async {
    backend = FakePartyBackend();
    party = await providerFor(backend, hostUser);
    await party.createParty(
        name: 'Friday quiz',
        maxMembers: 4,
        difficulty: 'beginner',
        totalRounds: 2,
        isPublic: true);
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    group('${mode.name} theme', () {
      Future<void> pump(WidgetTester tester, Widget home) async {
        // A small phone, to catch overflows.
        tester.view.physicalSize = const Size(360 * 3, 700 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        final theme = ThemeManager()..toggleTheme(mode == ThemeMode.dark);
        final auth = party.authProvider;
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: theme),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider(create: (_) => testProgressProvider(auth)),
            ChangeNotifierProvider(create: (_) => testClassesProvider(auth)),
            ChangeNotifierProvider.value(value: party),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: home,
          ),
        ));
        await settle(tester);
      }

      Future<void> unmount(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('dashboard and every tab render', (tester) async {
        await pump(tester, const DashboardScreen());
        expect(find.text('Ada Lovelace'.split(' ').first), findsNothing,
            reason: 'name comes from the signed-in user');
        expect(find.text("Today's missions"), findsOneWidget);
        expect(find.text('1 / 3 done'), findsOneWidget);

        for (final tab in ['Party', 'Badges', 'Settings', 'Home']) {
          await tester.tap(find.text(tab).last);
          await settle(tester);
        }
        await tester.tap(find.text('Badges').last);
        await settle(tester);
        expect(find.text('2 / 8'), findsOneWidget);
        await tester.tap(find.text('Progress'));
        await settle(tester);
        expect(find.text('100%'), findsOneWidget); // Bug Hunter
        await unmount(tester);
      });

      testWidgets('splash intro plays without errors', (tester) async {
        await pump(tester, const AnimatedCodingoSplashScreen());
        await settle(tester, seconds: 1); // ~3 s in, just before it leaves
        expect(find.text('LEARN • CODE • GROW'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('profile renders', (tester) async {
        await pump(tester, const ProfileScreen());
        expect(find.text('Elo rank'), findsOneWidget);
        expect(find.text('#12'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('login and signup render', (tester) async {
        await pump(tester, const LoginScreen());
        expect(find.text('Welcome back'), findsOneWidget);
        await tester.ensureVisible(find.text('Sign up'));
        await tester.tap(find.text('Sign up'));
        await settle(tester);
        expect(find.byType(SignupScreen), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('party lobby, quiz and results render', (tester) async {
        await pump(tester, const PartyLobbyScreen());
        expect(find.text('START GAME'), findsNothing);
        expect(find.text('Friday quiz'), findsOneWidget);
        await unmount(tester);

        await pump(
          tester,
          const PartyQuizScreen(questions: [
            PartyQuizQuestion(
                question: 'What does SQL stand for?',
                options: ['Structured Query Language', 'Simple Query Logic'],
                category: 'Databases'),
          ]),
        );
        await tester.tap(find.text('Structured Query Language'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Answer locked in. Waiting for the timer…'),
            findsOneWidget);
        await unmount(tester);

        await party.startParty();
        party.updateParty(backend.parties[party.party.partyId]!);
        party.beginGame(2);
        await party.answer(1, 0);
        await party.finishGame();
        await pump(tester, const PartyResultsScreen());
        await settle(tester, seconds: 4);
        expect(find.text('You won! 🏆'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('badge toast shows and dismisses itself', (tester) async {
        await pump(
            tester,
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showBadgeUnlocked(context, 'Architect'),
                    child: const Text('go'),
                  ),
                ),
              ),
            ));
        await tester.tap(find.text('go'));
        await tester.pump(const Duration(milliseconds: 800));
        expect(find.text('BADGE UNLOCKED'), findsOneWidget);
        await settle(tester, seconds: 4);
        expect(find.text('BADGE UNLOCKED'), findsNothing);
        await unmount(tester);
      });
    });
  }
}
