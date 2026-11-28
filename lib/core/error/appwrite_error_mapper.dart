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

Failure mapAppwriteException(AppwriteException e) {
  final message = e.message ?? 'Appwrite error';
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
