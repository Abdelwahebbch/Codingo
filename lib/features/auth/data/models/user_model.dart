import 'package:appwrite/models.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';

class UserModel extends AppUser {
  const UserModel({
    required super.id,
    required super.email,
    required super.name,
  });

  factory UserModel.fromAppwriteUser(User user) {
    return UserModel(id: user.$id, email: user.email, name: user.name);
  }
}
