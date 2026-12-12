import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeUser implements User {
  Object? reloadError;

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

void main() {
  final offline = FirebaseAuthException(code: 'network-request-failed');
  late _FakeAuth auth;
  late _FakeGoogle google;
  late CacheManager cache;
  late AuthRepositoryImpl repo;

  setUp(() {
    auth = _FakeAuth();
    google = _FakeGoogle();
    cache = CacheManager(MemoryCacheStore());
    repo = AuthRepositoryImpl(AuthRemoteDataSource(auth, google), cache);
  });

  group('session', () {
    test('returns the signed-in user, or null', () async {
      expect((await repo.getCurrentUser())?.name, 'Ada');
      auth.user = null;
      expect(await repo.getCurrentUser(), isNull);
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
