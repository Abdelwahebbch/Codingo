import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/class_mission_screen.dart';
import 'package:pfe_test/features/classes/presentation/screens/classes_screen.dart';
import 'package:pfe_test/features/classes/presentation/screens/join_class_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:provider/provider.dart';

import '../../helpers/fake_classes.dart';
import '../../helpers/fake_party_repository.dart';
import '../../helpers/ui_harness.dart';
import '../party/party_provider_test.dart' show hostUser, providerFor;

void main() {
  setUpAll(registerLocalUseCases);
  late PartyProvider party;
  late FakeClassesRepository server;
  late FakeNotifications notifications;
  late ClassesProvider classes;

  setUp(() async {
    party = await providerFor(FakePartyBackend(), hostUser);
    server = FakeClassesRepository()
      ..ids = ['k1']
      ..missions = [
        classMission('m1', failed: 1, dueAt: DateTime(2020)),
        classMission('m2', title: 'Solved one', solvedAt: DateTime(2027)),
        classMission('m3', title: 'Seen one', gaveUpAt: DateTime(2027)),
        classMission('m4', title: 'Fix it', type: MissionType.debug),
      ];
    notifications = FakeNotifications();
  });

  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    group('${mode.name} theme', () {
      Future<void> pump(WidgetTester tester, Widget home) async {
        // A small phone, to catch overflows.
        tester.view.physicalSize = const Size(360 * 3, 700 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final auth = party.authProvider;
        classes = testClassesProvider(auth,
            classes: server, notifications: notifications);
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeManager()),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider(create: (_) => testProgressProvider(auth)),
            ChangeNotifierProvider<PartyProvider>.value(value: party),
            ChangeNotifierProvider(create: (_) => classes),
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
        await settle(tester, seconds: 1);
      }

      Future<void> tap(WidgetTester tester, Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pump();
        await tester.tap(finder);
        await settle(tester, seconds: 1);
      }

      testWidgets('from the home tab to a class, and leaving it',
          (tester) async {
        await pump(tester, const DashboardScreen());
        expect(find.text('2 missions to do'), findsOneWidget);
        await tap(tester, find.text('My classes'));
        expect(find.text('2 of 4'), findsOneWidget);
        await tap(tester, find.text('Python on Saturday'));
        for (final status in ['Late', 'Solved', 'Answer seen', '100 XP']) {
          await tester.scrollUntilVisible(find.text(status), 100,
              scrollable: find.byType(Scrollable).last);
        }
        await tester.tap(find.byType(PopupMenuButton<void>));
        await settle(tester, seconds: 1);
        await tester.tap(find.text('Leave the class'));
        await settle(tester, seconds: 1);
        await tester.tap(find.text('Leave'));
        await settle(tester, seconds: 1);
        expect(server.left, ['k1']);
        expect(find.text('You are in no class yet'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('joining shows what the teacher will see', (tester) async {
        server.ids = [];
        await pump(tester, const JoinClassScreen());
        await tester.enterText(find.byType(TextField), 'k7pm 4qx');
        await tap(tester, find.text('FIND'));
        expect(find.textContaining('No class has this code'), findsOneWidget);

        server.onPreview = (code) {
          expect(code, 'K7PM4QX');
          return const ClassPreview(
              status: ClassCodeStatus.open,
              classId: 'k1',
              className: 'Python on Saturday',
              teacherName: 'Tina',
              centreName: 'Centre Lumière',
              language: 'Python',
              wasMember: true);
        };
        await tap(tester, find.text('FIND'));
        expect(find.textContaining('Centre Lumière'), findsOneWidget);
        await tap(tester, find.text('Français'));
        expect(find.text('Ce que votre enseignant verra'), findsOneWidget);
        await tap(tester, find.text('English'));
        expect(find.textContaining('earlier work'), findsOneWidget);
        expect(server.joined, isEmpty);
        await tester.scrollUntilVisible(find.text('JOIN THE CLASS'), 200,
            scrollable: find.byType(Scrollable).first);
        await tap(tester, find.text('JOIN THE CLASS'));
        expect(server.joined, ['K7PM4QX ${hostUser.name}']);
        expect(notifications.isOn, isTrue);
        expect(find.text('Teacher: Tina'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('a link opens the class over the dashboard', (tester) async {
        server
          ..ids = []
          ..onPreview =
              (_) => const ClassPreview(status: ClassCodeStatus.closed);
        await pump(tester, const DashboardScreen());
        classes.openLink(Uri.parse('codingo://join/K7PM4QX'));
        await settle(tester, seconds: 1);
        expect(find.textContaining('does not accept students'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('wrong, then right, with a hint', (tester) async {
        await pump(tester, ClassMissionScreen(mission: server.missions[0]));
        expect(server.started, ['m1']);
        await tap(tester, find.text('SUBMIT'));
        expect(server.sent, isEmpty, reason: 'nothing chosen');
        await tap(tester, find.text('4'));
        await tap(tester, find.text('SUBMIT'));
        expect(find.text('Not quite…'), findsOneWidget);
        await tap(tester, find.text('TRY AGAIN'));
        await tap(tester, find.text('Show hint 1 of 2'));
        expect(find.text('1. Think'), findsOneWidget);

        server.onAnswer = (_) async => const AnswerResult(
            isCorrect: true,
            xp: 60,
            isXpCapped: true,
            explanation: 'The end is left out.');
        await tap(tester, find.text('3'));
        await tap(tester, find.text('SUBMIT'));
        expect(find.textContaining("You've earned 60 XP"), findsOneWidget);
        expect(find.textContaining('The end is left out.'), findsOneWidget);
        expect(server.sent.map((a) => a.answer), ['4', '3']);
        await unmount(tester);
      });

      testWidgets('an answer that was not sent is shown until it is',
          (tester) async {
        server.onAnswer = (_) async => throw const NetworkFailure();
        await pump(tester, ClassMissionScreen(mission: server.missions[0]));
        await tap(tester, find.text('3'));
        await tap(tester, find.text('SUBMIT'));
        await tester.drag(find.byType(ListView).first, const Offset(0, 900));
        await settle(tester, seconds: 1);
        expect(find.text('Answer not sent yet'), findsOneWidget);
        server.onAnswer = (_) async => const AnswerResult(isCorrect: true);
        await tap(tester, find.text('Send again'));
        expect(find.text('Mission accomplished!'), findsOneWidget);
        expect(server.sent.map((a) => a.attemptId).toSet(), hasLength(1));
        await unmount(tester);
      });

      testWidgets('a result that came while the mission was closed',
          (tester) async {
        await pump(tester, const ClassesScreen());
        await classes.submit(server.missions[0], '4', 1);
        await settle(tester, seconds: 1);
        await tap(tester, find.text('Python on Saturday'));
        await tap(tester, find.text('Count the turns'));
        await settle(tester, seconds: 1);
        expect(find.text('Not quite…'), findsOneWidget);
        await unmount(tester);
      });

      testWidgets('giving up, code missions and the tutor', (tester) async {
        await pump(tester, ClassMissionScreen(mission: server.missions[0]));
        await tester.tap(find.byTooltip('See the answer'));
        await settle(tester, seconds: 1);
        await tester.tap(find.text('See the answer').last);
        await settle(tester, seconds: 1);
        expect(find.text('The end is left out.'), findsOneWidget);

        await unmount(tester);
        await pump(tester, ClassMissionScreen(mission: server.missions[3]));
        expect(find.text('main.py'), findsOneWidget);
        await tester.tap(find.text('Ask AI'));
        await settle(tester);
        await tester.enterText(find.byType(TextField).last, 'Why?');
        await settle(tester, seconds: 1);
        await tester.tap(find.byIcon(Icons.send_rounded));
        await settle(tester);
        expect(find.textContaining('Look at the end.', findRichText: true),
            findsWidgets);
        await unmount(tester);
      });

      testWidgets('archived, closing and empty classes', (tester) async {
        server.info = SchoolClass(
            id: 'k1',
            name: 'Python on Saturday',
            teacherName: 'Tina',
            language: 'Python',
            isArchived: true,
            deleteAt: DateTime(2027, 2, 1));
        await pump(tester, const ClassesScreen());
        await tap(tester, find.text('Python on Saturday'));
        expect(find.textContaining('will be deleted on'), findsOneWidget);
        await pump(tester, ClassMissionScreen(mission: server.missions[0]));
        expect(find.text('SUBMIT'), findsNothing);
        await unmount(tester);
      });
    });
  }

  testWidgets('class screens come to rest', (tester) async {
    final auth = party.authProvider;
    for (final home in [
      const ClassesScreen(),
      ClassMissionScreen(mission: server.missions[0]),
    ]) {
      await tester.pumpWidget(MultiProvider(
        key: UniqueKey(),
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(
              create: (_) => testClassesProvider(auth, classes: server)),
        ],
        child: MaterialApp(theme: AppTheme.darkTheme, home: home),
      ));
      await settle(tester, seconds: 5);
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
  });
}
