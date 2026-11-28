import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/learning_path/data/datasources/learning_resources_local_data_source.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/concept_detail_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/courses_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/documentation_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/learning_path_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/learning_resources_screen.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/resource_detail_screen.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/presentation/screens/mission_detail_screen.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/onboarding/presentation/screens/language_selection_screen.dart';
import 'package:pfe_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/features/party/presentation/screens/party_create_screen.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:pfe_test/features/settings/presentation/screens/edit_prog_lang_screen.dart';
import 'package:pfe_test/features/settings/presentation/screens/support_screens.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_party_repository.dart';
import '../helpers/ui_harness.dart';
import 'party/party_provider_test.dart' show providerFor, hostUser;

Mission _mission(String id, MissionType type,
        {String? code, List<dynamic>? options, String? conceptId}) =>
    Mission(
      id: id,
      title: 'Fix the off-by-one loop in the scoreboard',
      description: 'The loop skips the last player. Make it count everyone.',
      type: type,
      points: 120,
      difficulty: 3,
      initialCode: code,
      options: options,
      conceptId: conceptId,
    );

LearningPath _path() {
  final missions = [
    _mission('lp1', MissionType.singleChoice,
        options: ['a', 'b'], conceptId: 'c1')
      ..isCompleted = true,
    _mission('lp2', MissionType.ordering, options: ['x', 'y'], conceptId: 'c1'),
    _mission('lp3', MissionType.debug, code: 'print(1)', conceptId: 'c2'),
  ];
  final concepts = [
    Concept(
        id: 'c1',
        name: 'Variables and types',
        description: 'Store values and learn the basic data types.',
        category: 'Basics',
        difficulty: 1,
        estimatedHours: 2,
        prerequisites: const [],
        relatedMissionsIds: const ['lp1', 'lp2'],
        icon: '📦',
        relatedMissions: missions,
        startedAt: DateTime(2026, 1, 3)),
    Concept(
        id: 'c2',
        name: 'Loops',
        description: 'Repeat work with for and while loops.',
        category: 'Control flow',
        difficulty: 9, // out of range on purpose: must not crash
        estimatedHours: 3,
        prerequisites: const ['c1', 'missing-concept'],
        relatedMissionsIds: const ['lp3'],
        icon: '🔁',
        relatedMissions: missions),
  ];
  return LearningPath(
    id: 'path',
    language: 'Python',
    milestones: [
      LearningPathMilestone(
          id: 'm1',
          title: 'Getting started',
          description: 'Write your first programs.',
          conceptIds: const ['c1', 'c2'],
          order: 1,
          icon: '🚀',
          concepts: concepts),
      LearningPathMilestone(
          id: 'm2',
          title: 'Next steps',
          description: 'Coming soon.',
          conceptIds: const [],
          order: 2,
          icon: '🧭',
          concepts: concepts),
    ],
    concepts: concepts,
    missions: missions,
    startedAt: DateTime(2026, 1, 1),
    currentLevel: 'Beginner',
  );
}

void main() {
  late PartyProvider party;

  setUpAll(registerLocalUseCases);
  setUp(() async {
    party = await providerFor(FakePartyRepository(), hostUser);
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    group('${mode.name} theme', () {
      Future<void> pump(WidgetTester tester, Widget home) async {
        tester.view.physicalSize = const Size(360 * 3, 700 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final auth = party.authProvider;
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider(
                create: (_) =>
                    ThemeManager()..toggleTheme(mode == ThemeMode.dark)),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider(
              create: (_) => testProgressProvider(auth,
                  goals: const UserGoals(
                      answers: {'journey': 'Self-Taught Explorer'}, rate: 3),
                  path: _path()),
            ),
            ChangeNotifierProvider.value(value: party),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            // Like the app: screens open once the session has loaded.
            home: Builder(
                builder: (context) =>
                    context.watch<ProgressProvider>().isLoading
                        ? const SizedBox()
                        : home),
          ),
        ));
        await settle(tester);
      }

      Future<void> unmount(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox());
        await settle(tester, seconds: 1);
      }

      testWidgets('settings sub-screens', (tester) async {
        await pump(tester, const EditProgLangScreen());
        await tester.tap(find.text('Dart'));
        await settle(tester, seconds: 1);
        expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

        await pump(tester, const HelpCenterScreen());
        await tester.tap(find.text('What are badges?'));
        await settle(tester, seconds: 1);
        expect(find.textContaining('special achievements'), findsOneWidget);

        await pump(tester, const PrivacyPolicyScreen());
        expect(find.text('1. Data collection'), findsOneWidget);

        await pump(tester, const FeedbackBox());
        expect(find.text('SEND FEEDBACK'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('onboarding flow and language selection', (tester) async {
        await pump(tester, const OnboardingScreen());
        expect(find.text('Step 1 of 9'), findsOneWidget);
        await tester.tap(find.text('High School Student'));
        await settle(tester, seconds: 1);
        expect(find.text('Step 2 of 8'), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await settle(tester, seconds: 1);
        expect(find.text('High School Student'), findsOneWidget);

        await pump(
            tester,
            // Mutable: the screen may adjust the answers.
            LanguageSelectionScreen(
                answers: Map.of(const {
              'journey': 'High School Student',
              'student_objective_': 'Learn the basics',
            })));
        expect(find.text('START LEARNING'), findsOneWidget);
        expect(find.text('Recommended'), findsOneWidget);
        expect(find.textContaining('We suggest Python'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('edit profile and create party', (tester) async {
        await pump(tester, const EditProfileScreen());
        expect(find.text('Learning goals'), findsOneWidget);

        await pump(tester, const PartyCreateScreen(username: 'Ada'));
        await tester.tap(find.text('Advanced'));
        await tester.scrollUntilVisible(find.text('Private party'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text('Private party'));
        await settle(tester, seconds: 1);
        expect(find.text('Public party'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('mission detail for each challenge type and the AI tutor',
          (tester) async {
        for (final m in [
          _mission('d', MissionType.debug, code: 'for i in range(3):\n  pass'),
          _mission('s', MissionType.singleChoice, options: ['Yes', 'No']),
          _mission('mc', MissionType.multipleChoice,
              options: ['A', 'B', 'C'], code: 'x = 1'),
          _mission('o', MissionType.ordering, options: ['one', 'two']),
          _mission('t', MissionType.test, code: 'print(2 + 2)'),
        ]) {
          await pump(
              tester, MissionDetailScreen(isLearningPath: false, mission: m));
          expect(find.text('SUBMIT'), findsOneWidget);
        }
        await tester.tap(find.text('Ask AI'));
        await settle(tester);
        expect(find.text('AI Tutor'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('learning path tabs and concept detail', (tester) async {
        final path = _path();
        await pump(tester, LearningPathScreen(learningPath: path));
        expect(find.text('Overall progress'), findsOneWidget);
        await tester.tap(find.text('Milestones'));
        await settle(tester);
        expect(find.text('MILESTONE 1'), findsOneWidget);
        await tester.tap(find.text('Concepts'));
        await settle(tester);
        expect(find.text('In progress'), findsOneWidget);

        await pump(tester,
            ConceptDetailScreen(concept: path.concepts[1], learningPath: path));
        expect(find.text('Expert'), findsOneWidget);
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
        await settle(tester);
        expect(find.text('Practice missions'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('resource screens', (tester) async {
        const args = (conceptId: 'c1', conceptName: 'Loops');
        await pump(
            tester,
            LearningResourcesScreen(
                conceptId: args.conceptId, conceptName: args.conceptName));
        expect(find.text('Learning resources'), findsOneWidget);
        await tester.tap(find.text('Beginner').first);
        await settle(tester, seconds: 1);

        await pump(
            tester,
            CoursesScreen(
                conceptId: args.conceptId, conceptName: args.conceptName));
        await pump(
            tester,
            DocumentationScreen(
                conceptId: args.conceptId, conceptName: args.conceptName));

        final resource =
            const LearningResourcesLocalDataSource().getAllSampleResources()[0];
        await pump(tester, ResourceDetailScreen(resource: resource));
        expect(find.text('OPEN RESOURCE'), findsOneWidget);
        await unmount(tester);
      });
    });
  }
}
