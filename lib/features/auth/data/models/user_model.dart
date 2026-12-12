import 'package:firebase_auth/firebase_auth.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';

class UserModel extends AppUser {
  const UserModel({
    required super.id,
    required super.email,
    required super.name,
    required super.hasPassword,
  });

  factory UserModel.fromFirebaseUser(User user) {
    return UserModel(
      id: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
      hasPassword: user.providerData
          .any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID),
    );
  }
}
