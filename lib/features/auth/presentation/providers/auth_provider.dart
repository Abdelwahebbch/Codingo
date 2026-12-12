import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/entities/auth_status.dart';
import 'package:pfe_test/features/auth/domain/usecases/auth_usecases.dart';

export 'package:pfe_test/features/auth/domain/entities/auth_status.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required GetCurrentUser getCurrentUser,
    required SignIn signIn,
    required SignUp signUp,
    required SignInWithGoogle signInWithGoogle,
    required SignOut signOut,
    required SendPasswordReset sendPasswordReset,
    required DeleteAccount deleteAccount,
  })  : _getCurrentUser = getCurrentUser,
        _signIn = signIn,
        _signUp = signUp,
        _signInWithGoogle = signInWithGoogle,
        _signOut = signOut,
        _sendPasswordReset = sendPasswordReset,
        _deleteAccount = deleteAccount;

  final GetCurrentUser _getCurrentUser;
  final SignIn _signIn;
  final SignUp _signUp;
  final SignInWithGoogle _signInWithGoogle;
  final SignOut _signOut;
  final SendPasswordReset _sendPasswordReset;
  final DeleteAccount _deleteAccount;

  AppUser? _currentUser;
  bool _isLoading = false;
  AuthStatus _status = AuthStatus.uninitialized;
  final Completer<void> _initCompleter = Completer<void>();

  /// Completes after the first session check finishes.
  Future<void> get initialized => _initCompleter.future;
  AuthStatus get status => _status;
  bool get isLoading => _isLoading;
  AppUser? get currentUser => _currentUser;

  Future<void> init() async {
    try {
      _setLoading(true);
      _currentUser = await _getCurrentUser(const NoParams());
      _status = _currentUser != null
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
    } catch (e) {
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      debugPrint('AuthProvider.init - error: $e');
    } finally {
      _setLoading(false);
      if (!_initCompleter.isCompleted) _initCompleter.complete();
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) {
    return _run(
      'signUp',
      () => _signUp(SignUpParams(email: email, password: password, name: name)),
    );
  }

  Future<void> signIn({required String email, required String password}) {
    return _run(
      'signIn',
      () => _signIn(SignInParams(email: email, password: password)),
    );
  }

  Future<void> signInWithGoogle() {
    return _run('signInWithGoogle', () => _signInWithGoogle(const NoParams()));
  }

  Future<void> signOut() async {
    try {
      _setLoading(true);
      await _signOut(const NoParams());
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
    } catch (e) {
      debugPrint('AuthProvider.signOut - error: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> sendPasswordReset(String email) => _sendPasswordReset(email);

  /// Deletes the account. See [DeleteAccountParams] for [password].
  ///
  /// Listeners only hear about it once it is done: they reload the session
  /// on any earlier change, which would create the profile again.
  Future<void> deleteAccount({String? password}) async {
    await _deleteAccount(DeleteAccountParams(password: password));
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Runs an auth action, then refreshes the session state.
  Future<void> _run(String name, Future<void> Function() action) async {
    try {
      _setLoading(true);
      await action();
      await init();
    } catch (e) {
      debugPrint('AuthProvider.$name - error: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
