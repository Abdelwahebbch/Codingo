import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:pfe_test/core/network/appwrite_service.dart';
import 'package:pfe_test/features/auth/data/models/user_model.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._appwrite);

  final AppwriteService _appwrite;

  /// Returns the current user, or `null` when there is no session (401).
  Future<UserModel?> getCurrentUser() async {
    try {
      return UserModel.fromAppwriteUser(await _appwrite.account.get());
    } on AppwriteException catch (e) {
      if (e.code == 401) return null;
      rethrow;
    }
  }

  Future<void> createOAuthGoogleSession() {
    return _appwrite.account
        .createOAuth2Session(provider: OAuthProvider.google);
  }

  Future<void> createAccount({
    required String email,
    required String password,
    required String name,
  }) async {
    await _appwrite.account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: name,
    );
  }

  Future<void> createEmailSession({
    required String email,
    required String password,
  }) async {
    await _appwrite.account
        .createEmailPasswordSession(email: email, password: password);
    await _appwrite.account.get();
  }

  Future<void> deleteCurrentSession() {
    return _appwrite.account.deleteSession(sessionId: 'current');
  }
}
