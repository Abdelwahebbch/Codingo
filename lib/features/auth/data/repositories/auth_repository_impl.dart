import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<AppUser?> getCurrentUser() => guardAppwrite(_remote.getCurrentUser);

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
  Future<void> signOut() => guardAppwrite(_remote.deleteCurrentSession);
}
