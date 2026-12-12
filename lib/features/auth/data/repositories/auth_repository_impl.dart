import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, [this._cache]);

  final AuthRemoteDataSource _remote;

  /// Wiped on sign-out and account deletion.
  final CacheManager? _cache;

  @override
  Future<AppUser?> getCurrentUser() => guardFirebase(_remote.getCurrentUser);

  @override
  Future<void> signIn({required String email, required String password}) =>
      guardFirebase(
          () => _remote.signInWithEmail(email: email, password: password));

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) =>
      guardFirebase(() =>
          _remote.createAccount(email: email, password: password, name: name));

  @override
  Future<void> signInWithGoogle() => guardFirebase(_remote.signInWithGoogle);

  @override
  Future<void> sendPasswordReset(String email) =>
      guardFirebase(() => _remote.sendPasswordReset(email));

  @override
  Future<void> deleteAccount({String? password}) async {
    await guardFirebase(() => _remote.deleteAccount(password: password));
    await _cache?.clear();
  }

  @override
  Future<void> signOut() async {
    try {
      await guardFirebase(_remote.signOut);
    } finally {
      // Never leave one user's data on the device for the next one.
      await _cache?.clear();
    }
  }
}
