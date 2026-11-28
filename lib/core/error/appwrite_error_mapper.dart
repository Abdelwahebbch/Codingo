<<<<<<< HEAD
import 'dart:async';

=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:appwrite/appwrite.dart';
import 'package:pfe_test/core/error/failures.dart';

/// Runs [action] and converts any [AppwriteException] into a [Failure].
Future<T> guardAppwrite<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on AppwriteException catch (e) {
    throw mapAppwriteException(e);
  }
}

<<<<<<< HEAD
/// Whether [error] means the backend could not be reached. The SDK wraps
/// socket and HTTP client errors in an [AppwriteException] without a code.
bool isOfflineError(Object error) =>
    error is NetworkFailure ||
    error is TimeoutException ||
    (error is AppwriteException && (error.code == null || error.code == 0));

Failure mapAppwriteException(AppwriteException e) {
  final message = e.message ?? 'Appwrite error';
  if (isOfflineError(e)) return NetworkFailure(message);
=======
Failure mapAppwriteException(AppwriteException e) {
  final message = e.message ?? 'Appwrite error';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  switch (e.code) {
    case 401:
      return UnauthorizedFailure(message);
    case 404:
      return NotFoundFailure(message);
    case 409:
      return ConflictFailure(message);
    default:
      return ServerFailure(message);
  }
}
