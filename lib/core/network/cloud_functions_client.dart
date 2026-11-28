import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pfe_test/core/error/failures.dart';

/// Calls Appwrite cloud functions over HTTP.
class CloudFunctionsClient {
  CloudFunctionsClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final http.Client _http;

  /// POSTs [body] (a JSON-encodable value or a pre-encoded string) and
  /// returns the decoded JSON response.
  Future<dynamic> post(String url, Object body) async {
    final responseBody = await postRaw(url, body);
    try {
      return jsonDecode(responseBody);
    } on FormatException {
      throw const ServerFailure('Invalid response from cloud function');
    }
  }

  /// POSTs [body] and returns the raw response body without decoding it.
  Future<String> postRaw(String url, Object body) async {
    try {
      final response = await _http.post(
        Uri.parse(url),
        body: body is String ? body : jsonEncode(body),
      );
      return response.body;
    } on http.ClientException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  /// GETs [url] and returns the raw response body.
  Future<String> get(String url) async {
    try {
      final response = await _http.get(Uri.parse(url));
      return response.body;
    } on http.ClientException catch (e) {
      throw ServerFailure(e.message);
    }
  }
}
