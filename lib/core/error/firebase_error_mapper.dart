import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:pfe_test/core/error/failures.dart';

/// Runs [action] and converts any Firebase error into a [Failure].
Future<T> guardFirebase<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseException catch (e) {
    throw mapFirebaseException(e);
  } on TimeoutException catch (e) {
    throw NetworkFailure(e.message ?? 'Timed out');
  }
}

const _offlineCodes = {
  'unavailable', // Firestore, Functions
  'deadline-exceeded', // Firestore, Functions
  'network-request-failed', // Auth
  'retry-limit-exceeded', // Storage
};

/// Whether [error] means the backend could not be reached.
bool isOfflineError(Object error) =>
    error is NetworkFailure ||
    error is TimeoutException ||
    (error is FirebaseException && _offlineCodes.contains(error.code));

/// Auth, Firestore, Functions and Storage all report errors as a
/// [FirebaseException] with a service-specific code.
Failure mapFirebaseException(FirebaseException e) {
  final message = e.message ?? e.code;
  if (isOfflineError(e)) return NetworkFailure(message);
  if (e is FirebaseFunctionsException) {
    final details = e.details;
    if (details is Map && details['reason'] is String) {
      return RefusedFailure(details['reason'] as String, message);
    }
  }
  return switch (e.code) {
    'unauthenticated' ||
    'permission-denied' ||
    'unauthorized' ||
    'invalid-credential' ||
    'wrong-password' ||
    'user-mismatch' ||
    'user-not-found' ||
    'user-disabled' =>
      UnauthorizedFailure(message),
    'not-found' || 'object-not-found' => NotFoundFailure(message),
    'already-exists' || 'email-already-in-use' => ConflictFailure(message),
    _ => ServerFailure(message),
  };
}
