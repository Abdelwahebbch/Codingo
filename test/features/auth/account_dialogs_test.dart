import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';
import 'package:pfe_test/features/auth/domain/usecases/auth_usecases.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/auth/presentation/screens/login_screen.dart';
import 'package:pfe_test/features/settings/presentation/screens/settings_screen.dart';
import 'package:provider/provider.dart';

import '../../helpers/ui_harness.dart';

class _FakeAuthRepository implements AuthRepository {
  AppUser? user;
  Failure? failure;
  final resets = <String>[];
  final deletions = <String?>[];

  @override
  Future<AppUser?> getCurrentUser() async => user;

  @override
  Future<void> sendPasswordReset(String email) async {
    if (failure != null) throw failure!;
    resets.add(email);
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    if (failure != null) throw failure!;
    deletions.add(password);
    user = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuthRepository repo;
  late AuthProvider auth;

  setUp(() {
    repo = _FakeAuthRepository();
    auth = AuthProvider(
      getCurrentUser: GetCurrentUser(repo),
      signIn: SignIn(repo),
      signUp: SignUp(repo),
      signInWithGoogle: SignInWithGoogle(repo),
      signOut: SignOut(repo),
      sendPasswordReset: SendPasswordReset(repo),
      deleteAccount: DeleteAccount(repo),
    );
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    // A small phone, to catch overflows.
    tester.view.physicalSize = const Size(360 * 3, 700 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => testProgressProvider(auth)),
        ChangeNotifierProvider(create: (_) => testClassesProvider(auth)),
      ],
      child: MaterialApp(theme: AppTheme.darkTheme, home: home),
    ));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await settle(tester);
  }

  final dialogField = find.descendant(
      of: find.byType(AlertDialog), matching: find.byType(TextField));

  group('forgot password', () {
    testWidgets('sends a link to the typed address', (tester) async {
      await pump(tester, const LoginScreen());
      await tester.enterText(find.byType(TextField).first, 'ada@example.com ');
      await tap(tester, 'Forgot password?');
      await tap(tester, 'Send link');
      expect(repo.resets, ['ada@example.com']);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('If ada@example.com has an account'),
          findsOneWidget);
    });

    testWidgets('refuses a bad address and reports errors', (tester) async {
      await pump(tester, const LoginScreen());
      await tap(tester, 'Forgot password?');
      await tester.enterText(dialogField, 'ada');
      await tap(tester, 'Send link');
      expect(find.text('Enter a valid email address.'), findsOneWidget);

      repo.failure = const NetworkFailure();
      await tester.enterText(dialogField, 'ada@example.com');
      await tap(tester, 'Send link');
      expect(find.text('No internet connection.'), findsOneWidget);
      expect(repo.resets, isEmpty);
    });
  });

  group('delete account', () {
    Future<void> openSettings(WidgetTester tester,
        {bool hasPassword = true}) async {
      repo.user = AppUser(
          id: 'u1',
          email: 'ada@example.com',
          name: 'Ada',
          hasPassword: hasPassword);
      await pump(tester, const Scaffold(body: SettingsScreen()));
      await auth.init();
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Delete account'), 200,
          scrollable: find.byType(Scrollable).first);
      await tap(tester, 'Delete account');
    }

    testWidgets('asks for the password, then returns to login', (tester) async {
      await openSettings(tester);
      await tap(tester, 'Delete');
      expect(find.text('Enter your password.'), findsOneWidget);
      expect(repo.deletions, isEmpty);

      repo.failure = const UnauthorizedFailure();
      await tester.enterText(dialogField, 'wrong');
      await tap(tester, 'Delete');
      expect(find.text('Wrong password.'), findsOneWidget);

      repo.failure = null;
      await tester.enterText(dialogField, 'secret');
      var changes = 0;
      auth.addListener(() {
        changes++;
        expect(auth.status, AuthStatus.unauthenticated,
            reason: 'an earlier change would create the profile again');
      });
      await tap(tester, 'Delete');
      expect(repo.deletions, ['secret']);
      expect(changes, 1);
      expect(auth.currentUser, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
      expect(find.text('Your account was deleted.'), findsOneWidget);
    });

    testWidgets('Google accounts confirm without a password', (tester) async {
      await openSettings(tester, hasPassword: false);
      expect(dialogField, findsNothing);

      // Closing the account picker changes nothing.
      repo.failure = const CancelledFailure();
      await tap(tester, 'Delete');
      expect(find.byType(AlertDialog), findsOneWidget);

      repo.failure = null;
      await tap(tester, 'Delete');
      expect(repo.deletions, [null]);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('cancelling deletes nothing', (tester) async {
      await openSettings(tester);
      await tap(tester, 'Cancel');
      expect(repo.deletions, isEmpty);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
