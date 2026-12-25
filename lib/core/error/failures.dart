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

/// The device could not reach the backend (offline, timeout).
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

/// The backend refused, for a [reason] it names, such as `alreadySolved`.
class RefusedFailure extends Failure {
  const RefusedFailure(this.reason, [super.message = 'Refused']);

  final String reason;
}

/// Any other backend error.
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error']);
}

/// The user dismissed the operation; there is nothing to report.
class CancelledFailure extends Failure {
  const CancelledFailure([super.message = 'Cancelled']);
}
