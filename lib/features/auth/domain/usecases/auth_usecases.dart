import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/domain/repositories/auth_repository.dart';

class GetCurrentUser implements UseCase<AppUser?, NoParams> {
  const GetCurrentUser(this._repository);
  final AuthRepository _repository;

  @override
  Future<AppUser?> call(NoParams params) => _repository.getCurrentUser();
}

class SignInParams {
  const SignInParams({required this.email, required this.password});
  final String email;
  final String password;
}

class SignIn implements UseCase<void, SignInParams> {
  const SignIn(this._repository);
  final AuthRepository _repository;

  @override
  Future<void> call(SignInParams params) =>
      _repository.signIn(email: params.email, password: params.password);
}

class SignUpParams {
  const SignUpParams({
    required this.email,
    required this.password,
    required this.name,
  });
  final String email;
  final String password;
  final String name;
}

class SignUp implements UseCase<void, SignUpParams> {
  const SignUp(this._repository);
  final AuthRepository _repository;

  @override
  Future<void> call(SignUpParams params) => _repository.signUp(
        email: params.email,
        password: params.password,
        name: params.name,
      );
}

class SignInWithGoogle implements UseCase<void, NoParams> {
  const SignInWithGoogle(this._repository);
  final AuthRepository _repository;

  @override
  Future<void> call(NoParams params) => _repository.signInWithGoogle();
}

class SignOut implements UseCase<void, NoParams> {
  const SignOut(this._repository);
  final AuthRepository _repository;

  @override
  Future<void> call(NoParams params) => _repository.signOut();
}
