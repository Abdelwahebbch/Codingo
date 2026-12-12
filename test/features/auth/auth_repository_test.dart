import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeUserInfo implements UserInfo {
  _FakeUserInfo(this.providerId);
  @override
  final String providerId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUser implements User {
  Object? reloadError;
  Object? reauthError;
  AuthCredential? reauthenticatedWith;

  @override
  List<UserInfo> providerData = [_FakeUserInfo('password')];

  @override
  Future<UserCredential> reauthenticateWithCredential(
      AuthCredential credential) async {
    if (reauthError != null) throw reauthError!;
    reauthenticatedWith = credential;
    return _FakeUserCredential();
  }

  @override
  String get uid => 'u1';
  @override
  String? get email => 'ada@example.com';
  @override
  String? get displayName => 'Ada';

  @override
  Future<void> reload() async {
    if (reloadError != null) throw reloadError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuth implements FirebaseAuth {
  _FakeUser? user = _FakeUser();
  Object? signOutError;
  AuthCredential? credential;
  Object? resetError;
  final resetEmails = <String>[];

  @override
  Future<void> sendPasswordResetEmail(
      {required String email, ActionCodeSettings? actionCodeSettings}) async {
    if (resetError != null) throw resetError!;
    resetEmails.add(email);
  }

  @override
  User? get currentUser => user;

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
    user = null;
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    this.credential = credential;
    return _FakeUserCredential();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogleAccount implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'google-token');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGoogle implements GoogleSignIn {
  int initialized = 0;
  int signedOut = 0;
  GoogleSignInExceptionCode? failure;

  @override
  Future<GoogleSignInAccount> authenticate(
      {List<String> scopeHint = const []}) async {
    if (failure != null) throw GoogleSignInException(code: failure!);
    return _FakeGoogleAccount();
  }

  @override
  Future<void> signOut() async => signedOut++;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #initialize) {
      initialized++;
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

class _FakeFunctions implements CloudFunctionsClient {
  final calls = <String>[];
  Failure? failure;

  @override
  Future<Map<String, dynamic>> call(String name,
      [Map<String, dynamic> data = const {},
      Duration timeout = const Duration(seconds: 60)]) async {
    if (failure != null) throw failure!;
    calls.add(name);
    return {'deleted': true};
  }
}

void main() {
  final offline = FirebaseAuthException(code: 'network-request-failed');
  late _FakeAuth auth;
  late _FakeGoogle google;
  late _FakeFunctions functions;
  late CacheManager cache;
  late AuthRepositoryImpl repo;

  setUp(() {
    auth = _FakeAuth();
    google = _FakeGoogle();
    functions = _FakeFunctions();
    cache = CacheManager(MemoryCacheStore());
    repo = AuthRepositoryImpl(
        AuthRemoteDataSource(auth, google, functions), cache);
  });

  group('session', () {
    test('returns the signed-in user, or null', () async {
      expect((await repo.getCurrentUser())?.name, 'Ada');
      auth.user = null;
      expect(await repo.getCurrentUser(), isNull);
    });

    test('knows whether the account has a password', () async {
      expect((await repo.getCurrentUser())?.hasPassword, isTrue);
      auth.user!.providerData = [_FakeUserInfo('google.com')];
      expect((await repo.getCurrentUser())?.hasPassword, isFalse);
    });

    test('offline start keeps the saved session', () async {
      // Android reports some connection errors as internal errors.
      for (final error in [
        offline,
        FirebaseAuthException(code: 'internal-error'),
      ]) {
        auth.user!.reloadError = error;
        expect((await repo.getCurrentUser())?.id, 'u1');
      }
    });

    test('a removed account is signed out', () async {
      auth.user!.reloadError = FirebaseAuthException(code: 'user-not-found');
      expect(await repo.getCurrentUser(), isNull);
      expect(auth.user, isNull);
    });
  });

  group('Google sign-in', () {
    test('signs in to Firebase with the picked account', () async {
      await repo.signInWithGoogle();
      await repo.signInWithGoogle();
      expect((auth.credential! as OAuthCredential).idToken, 'google-token');
      expect(google.initialized, 1);
    });

    test('closing the picker is a CancelledFailure', () async {
      google.failure = GoogleSignInExceptionCode.canceled;
      await expectLater(
          repo.signInWithGoogle(), throwsA(isA<CancelledFailure>()));
      expect(auth.credential, isNull);
    });

    test('setup errors are reported', () async {
      google.failure = GoogleSignInExceptionCode.clientConfigurationError;
      await expectLater(repo.signInWithGoogle(), throwsA(isA<ServerFailure>()));
    });
  });

  group('password reset', () {
    test('sends the email', () async {
      await repo.sendPasswordReset('ada@example.com');
      expect(auth.resetEmails, ['ada@example.com']);
    });

    test('does not reveal that an address is unknown', () async {
      auth.resetError = FirebaseAuthException(code: 'user-not-found');
      await repo.sendPasswordReset('nobody@example.com');
    });

    test('reports other errors', () async {
      auth.resetError = offline;
      await expectLater(repo.sendPasswordReset('ada@example.com'),
          throwsA(isA<NetworkFailure>()));
    });
  });

  group('account deletion', () {
    setUp(() => cache.writeValue('row|user_profiles|u1', {'a': 1}));

    /// Nothing was deleted and the user is still signed in.
    Future<void> expectUntouched() async {
      expect(functions.calls, isEmpty);
      expect(auth.user, isNotNull);
      expect(await cache.readValue('row|user_profiles|u1'), isNotNull);
    }

    test('confirms the password, deletes, signs out and wipes the cache',
        () async {
      final user = auth.user!;
      await repo.deleteAccount(password: 'secret');
      final credential = user.reauthenticatedWith! as EmailAuthCredential;
      expect(credential.email, 'ada@example.com');
      expect(credential.password, 'secret');
      expect(functions.calls, ['deleteAccount']);
      expect(auth.user, isNull);
      expect(await cache.readValue('row|user_profiles|u1'), isNull);
    });

    test('confirms with Google when there is no password', () async {
      final user = auth.user!;
      await repo.deleteAccount();
      expect((user.reauthenticatedWith! as OAuthCredential).idToken,
          'google-token');
      expect(functions.calls, ['deleteAccount']);
    });

    test('stops on a wrong password or another Google account', () async {
      for (final code in ['invalid-credential', 'wrong-password']) {
        auth.user!.reauthError = FirebaseAuthException(code: code);
        await expectLater(repo.deleteAccount(password: 'x'),
            throwsA(isA<UnauthorizedFailure>()));
      }
      auth.user!.reauthError = FirebaseAuthException(code: 'user-mismatch');
      await expectLater(
          repo.deleteAccount(), throwsA(isA<UnauthorizedFailure>()));
      await expectUntouched();
    });

    test('stops when the Google picker is closed', () async {
      google.failure = GoogleSignInExceptionCode.canceled;
      await expectLater(repo.deleteAccount(), throwsA(isA<CancelledFailure>()));
      await expectUntouched();
    });

    test('stays signed in when the server fails', () async {
      functions.failure = const ServerFailure();
      await expectLater(repo.deleteAccount(password: 'secret'),
          throwsA(isA<ServerFailure>()));
      await expectUntouched();
    });
  });

  group('sign-out', () {
    test('signs out of Firebase and Google and wipes the cache', () async {
      await cache.writeValue('row|user_profiles|u1', {'a': 1});
      await repo.signOut();
      expect(auth.user, isNull);
      expect(google.signedOut, 1);
      expect(await cache.readValue('row|user_profiles|u1'), isNull);
    });

    test('wipes the cache even if it fails', () async {
      await cache.writeValue('row|user_profiles|u1', {'a': 1});
      auth.signOutError = offline;
      await expectLater(repo.signOut(), throwsA(isA<NetworkFailure>()));
      expect(await cache.readValue('row|user_profiles|u1'), isNull);
    });
  });
}
