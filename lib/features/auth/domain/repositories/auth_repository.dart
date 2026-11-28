import 'package:pfe_test/features/auth/domain/entities/app_user.dart';

abstract interface class AuthRepository {
  /// The signed-in user, or `null` when there is no active session.
  Future<AppUser?> getCurrentUser();

  /// Signs in with email and password. An already active session is reused.
  Future<void> signIn({required String email, required String password});

  /// Creates an account and signs in. Throws a `ConflictFailure` when the
  /// email is already registered.
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  });

  Future<void> signInWithGoogle();

  Future<void> signOut();
}
