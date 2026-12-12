import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/auth/data/models/user_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._auth, this._google, this._functions);

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final CloudFunctionsClient _functions;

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

  /// Signs in to Firebase with a Google account picked on the device.
  Future<void> signInWithGoogle() async {
    await _auth.signInWithCredential(await _pickGoogleAccount());
  }

  /// Shows Android's own account picker (Credential Manager). Throws a
  /// [CancelledFailure] when the user closes it.
  Future<AuthCredential> _pickGoogleAccount() async {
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
    return GoogleAuthProvider.credential(idToken: idToken);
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

  /// Emails a link to choose a new password. An unknown address is not
  /// reported, so nobody can find out who has an account.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') rethrow;
    }
  }

  /// Confirms who the user is, with their [password] or, without one, their
  /// Google account. Then deletes the account and its data, and signs out.
  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) throw const UnauthorizedFailure();
    await user.reauthenticateWithCredential(password == null
        ? await _pickGoogleAccount()
        : EmailAuthProvider.credential(email: user.email!, password: password));
    await _functions.call(
        CloudFunctions.deleteAccount, const {}, const Duration(minutes: 5));
    await signOut();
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
