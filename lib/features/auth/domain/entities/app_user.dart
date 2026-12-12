/// The signed-in account.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.hasPassword = true,
  });

  final String id;
  final String email;
  final String name;

  /// False when the account can only sign in with Google.
  final bool hasPassword;
}
