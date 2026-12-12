import 'package:pfe_test/features/auth/domain/entities/app_user.dart';

abstract interface class AuthRepository {
  /// The signed-in user, or `null` when there is no active session.
  Future<AppUser?> getCurrentUser();

  /// Signs in with email and password.
  Future<void> signIn({required String email, required String password});

  /// Creates an account and signs in. Throws a `ConflictFailure` when the
  /// email is already registered.
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  });

  /// Signs in with a Google account picked on the device. Throws a
  /// `CancelledFailure` when the user closes the account picker.
  Future<void> signInWithGoogle();

  /// Emails a link to choose a new password. Completes normally when no
  /// account has this [email].
  Future<void> sendPasswordReset(String email);

  /// Permanently deletes the signed-in account and its data, then signs out.
  ///
  /// The user confirms with their [password], or by picking their Google
  /// account when it is null. Throws an `UnauthorizedFailure` when that is
  /// not the right one, and a `CancelledFailure` when the picker is closed.
  Future<void> deleteAccount({String? password});

  Future<void> signOut();
}
