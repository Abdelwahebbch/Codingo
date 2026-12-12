import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/data/models/user_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._auth, this._google);

  final FirebaseAuth _auth;
  final GoogleSignIn _google;

  /// The plugin must be initialized exactly once. The server client id comes
  /// from the web client in `google-services.json`.
  late final Future<void> _googleReady = _google.initialize();

  static const _sessionEndedCodes = {
    'user-not-found',
    'user-disabled',
    'user-token-expired',
    'invalid-user-token',
  };

  /// Returns the current user, or `null` when nobody is signed in or the
  /// account was removed. Firebase keeps the session on the device, so this
  /// also works offline.
  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
    } on FirebaseAuthException catch (e) {
      if (_sessionEndedCodes.contains(e.code)) {
        await _auth.signOut();
        return null;
      }
      // Usually offline, which Android may report as an internal error.
      debugPrint('AuthRemoteDataSource - using the saved session: ${e.code}');
    }
    return UserModel.fromFirebaseUser(_auth.currentUser ?? user);
  }

  /// Shows Android's own account picker (Credential Manager) and signs in to
  /// Firebase with the chosen account. Throws a [CancelledFailure] when the
  /// user closes the picker.
  Future<void> signInWithGoogle() async {
    await _googleReady;
    final String? idToken;
    try {
      final account = await _google.authenticate();
      idToken = account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      // Android also reports some setup mistakes (a signing certificate that
      // is not registered in Firebase) as a cancellation, so always log it.
      debugPrint('AuthRemoteDataSource - Google sign-in: $e');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const CancelledFailure();
      }
      throw ServerFailure(e.description ?? e.code.name);
    }
    await _auth
        .signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
  }

  /// Creates an account and signs in to it.
  Future<void> createAccount({
    required String email,
    required String password,
    required String name,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    await credential.user!.updateDisplayName(name);
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    try {
      // Lets the user pick another Google account next time.
      await _googleReady;
      await _google.signOut();
    } catch (e) {
      debugPrint('AuthRemoteDataSource - Google sign-out: $e');
    }
  }
}
