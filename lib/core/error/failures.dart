/// Errors that cross the data → domain → presentation boundary.
///
/// Data sources throw backend-specific exceptions; repository
/// implementations translate them into these types so that the domain and
/// presentation layers never depend on the backend SDK.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// The requested record does not exist.
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Not found']);
}

/// The user is not signed in, or the session expired.
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Unauthorized']);
}

/// The record already exists (for example, the email is already registered).
class ConflictFailure extends Failure {
  const ConflictFailure([super.message = 'Already exists']);
}

<<<<<<< HEAD
/// The device could not reach the backend (offline, timeout).
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

/// Any other backend error.
=======
/// Any other backend or network error.
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error']);
}
