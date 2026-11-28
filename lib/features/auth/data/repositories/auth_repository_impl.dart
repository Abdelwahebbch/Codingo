import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/cache/cache_manager.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
<<<<<<< HEAD
  AuthRepositoryImpl(this._remote, [this._cache]);

  final AuthRemoteDataSource _remote;

  /// Remembers the signed-in user so the app can start offline; wiped on
  /// sign-out together with all other cached data.
  final CacheManager? _cache;
  static const _userKey = 'auth|user';

  @override
  Future<AppUser?> getCurrentUser() {
    return guardAppwrite(() async {
      try {
        final user = await _remote.getCurrentUser();
        if (user == null) {
          await _cache?.removeValue(_userKey);
        } else {
          await _cache?.writeValue(_userKey,
              {'id': user.id, 'email': user.email, 'name': user.name});
        }
        return user;
      } catch (e) {
        if (isOfflineError(e)) {
          final cached = await _cache?.readValue(_userKey);
          if (cached is Map<String, dynamic>) {
            debugPrint('AuthRepository - offline, using the cached user');
            return AppUser(
              id: cached['id'] as String,
              email: cached['email'] as String,
              name: cached['name'] as String,
            );
          }
        }
        rethrow;
      }
    });
  }
=======
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<AppUser?> getCurrentUser() => guardAppwrite(_remote.getCurrentUser);
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

  @override
  Future<void> signIn({required String email, required String password}) {
    return guardAppwrite(() async {
      try {
        await _remote.createEmailSession(email: email, password: password);
      } on AppwriteException catch (e) {
        if (e.type != 'user_session_already_exists') rethrow;
        debugPrint(
            'AuthRepository.signIn - session already active, reusing it');
      }
    });
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) {
    return guardAppwrite(() async {
      await _remote.createAccount(email: email, password: password, name: name);
      await _remote.createEmailSession(email: email, password: password);
    });
  }

  @override
  Future<void> signInWithGoogle() =>
      guardAppwrite(_remote.createOAuthGoogleSession);

  @override
<<<<<<< HEAD
  Future<void> signOut() async {
    try {
      await guardAppwrite(_remote.deleteCurrentSession);
    } finally {
      // Never leave one user's data on the device for the next one.
      await _cache?.clear();
    }
  }
=======
  Future<void> signOut() => guardAppwrite(_remote.deleteCurrentSession);
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
}
