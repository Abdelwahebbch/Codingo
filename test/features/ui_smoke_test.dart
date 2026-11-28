import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/auth/presentation/screens/signup_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
<<<<<<< HEAD
=======
import 'package:pfe_test/features/learning_path/domain/usecases/learning_path_usecases.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/missions/domain/usecases/mission_usecases.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/party/presentation/screens/party_lobby_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_quiz_screen.dart';
import 'package:pfe_test/features/party/presentation/screens/party_results_screen.dart';
<<<<<<< HEAD
import 'package:pfe_test/features/profile/presentation/screens/profile_screen.dart';
import 'package:pfe_test/features/profile/presentation/widgets/badge_unlocked_toast.dart';
import 'package:pfe_test/features/splash/presentation/screens/splash_screen.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_party_repository.dart';
import '../helpers/ui_harness.dart';
import 'party/party_provider_test.dart' show providerFor, hostUser;

=======
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/screens/profile_screen.dart';
import 'package:pfe_test/features/profile/presentation/widgets/badge_unlocked_toast.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_party_repository.dart';
import '../helpers/fakes.dart';
import 'party/party_provider_test.dart' show providerFor, hostUser;

class _FakeTutor implements TutorRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [ProgressProvider] over in-memory fakes, signed out (so it never
/// loads), with [progress] filled in by hand.
ProgressProvider _progressProvider(AuthProvider auth) {
  final profile = FakeProfileRepository();
  final missions = FakeMissionRepository();
  final goals = FakeGoalsRepository();
  final paths = FakeLearningPathRepository();
  final tutor = _FakeTutor();
  final addPoints = AddPoints(profile);
  final rating = UpdateSkillRating(profile, goals);
  final provider = ProgressProvider(
    authProvider: auth,
    loadUserSession: LoadUserSession(profile, missions, goals, paths),
    completeOnboarding: CompleteOnboarding(goals, missions),
    updateUserGoals: UpdateUserGoals(goals),
    updateEducationPeriod: UpdateEducationPeriod(goals),
    addPoints: addPoints,
    addExperience: AddExperience(profile),
    updateProfile: UpdateProfile(profile),
    updateProgrammingLanguage: UpdateProgrammingLanguage(profile),
    checkMissionAnswer: CheckMissionAnswer(tutor),
    askTutor: AskTutor(tutor),
    useAiHint: UseAiHint(missions, profile, addPoints),
    appendConversationMessage: AppendConversationMessage(missions),
    completeMission: CompleteMission(
        missions, profile, rating, AwardBadges(profile, addPoints)),
    surrenderMission: SurrenderMission(missions, rating),
    recordMissionFailure: RecordMissionFailure(missions, profile),
    saveLearningPath: SaveLearningPath(paths),
    completeLearningPathMission: CompleteLearningPathMission(paths),
  );
  final seeded = UserProgress(username: '', progLanguage: '');
  profile
    ..profile = seeded
    ..rank = 12;
  seeded
    ..username = 'Ada Lovelace'
    ..progLanguage = 'python'
    ..experience = 3200
    ..totalPoints = 1240
    ..rank = 12
    ..elo = 1350
    ..nbMissions = 18
    ..bio = 'Loves recursion'
    ..earnedBadges = ['Bug Hunter', 'Code Ninja']
    ..badgesProgress = {
      'debug': 10,
      'complete': 4,
      'multipleChoice': 3,
      'ordering': 2,
      'singleChoice': 7,
      'test': 5,
    };
  missions.daily = [
    mission(id: 'a', type: MissionType.debug),
    mission(id: 'b', type: MissionType.ordering, isCompleted: true),
    mission(id: 'c', type: MissionType.multipleChoice)..isSurrendered = true,
  ];
  return provider;
}

/// Advances time frame by frame so animations can start and finish.
Future<void> settle(WidgetTester tester, {int seconds = 2}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
void main() {
  late PartyProvider party;
  late FakePartyRepository repo;

  setUp(() async {
    repo = FakePartyRepository();
    party = await providerFor(repo, hostUser);
    await party.createParty(
        name: 'Friday quiz',
        maxMembers: 4,
        difficulty: 'beginner',
        gameMode: 'quiz',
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
<<<<<<< HEAD
            ChangeNotifierProvider(create: (_) => testProgressProvider(auth)),
=======
            ChangeNotifierProvider(create: (_) => _progressProvider(auth)),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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

<<<<<<< HEAD
      testWidgets('splash intro plays without errors', (tester) async {
        await pump(tester, const AnimatedCodingoSplashScreen());
        await settle(tester, seconds: 1); // ~3 s in, just before it leaves
        expect(find.text('LEARN • CODE • GROW'), findsOneWidget);
        await unmount(tester);
      });

=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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
                correct: 0,
                category: 'Databases'),
          ]),
        );
        await tester.tap(find.text('Structured Query Language'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Answer locked in. Waiting for the timer…'),
            findsOneWidget);
        await unmount(tester);

        party.partyMember.score = 20;
        await party.submitAnswer();
        await pump(tester, PartyResultsScreen(rowId: party.party.partyId));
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
