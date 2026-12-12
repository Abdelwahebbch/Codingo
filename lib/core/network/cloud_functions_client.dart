import 'package:cloud_functions/cloud_functions.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';

/// Calls the app's Cloud Functions as the signed-in user.
class CloudFunctionsClient {
  CloudFunctionsClient({FirebaseFunctions? functions})
      : _functions = functions ??
            FirebaseFunctions.instanceFor(region: CloudFunctions.region);

  final FirebaseFunctions _functions;

  /// Calls the function [name] with the JSON-encodable [data] and returns
  /// its result. Throws a `Failure` when the call fails.
  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> data = const {},
    Duration timeout = const Duration(seconds: 60),
  ]) {
    return guardFirebase(() async {
      final result = await _functions
          .httpsCallable(name, options: HttpsCallableOptions(timeout: timeout))
          .call<Object?>(data);
      return Map<String, dynamic>.from(result.data as Map);
    });
  }
}
