import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Unsent answers in shared preferences. Not in the cache, which is wiped on
/// sign-out: an answer must not be lost with it.
class PendingAnswersLocalDataSource {
  PendingAnswersLocalDataSource(
      {Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _preferences;

  static String _keysOf(String userId) => 'codingo.unsent.$userId.';

  Future<List<Map<String, dynamic>>> load(String userId) async {
    final prefs = await _preferences();
    final answers = <Map<String, dynamic>>[];
    for (final key in prefs.getKeys().toList()) {
      if (!key.startsWith(_keysOf(userId))) continue;
      try {
        answers.add(jsonDecode(prefs.getString(key)!) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('PendingAnswersLocalDataSource - unreadable $key: $e');
      }
    }
    return answers;
  }

  Future<void> save(
      String userId, String missionId, Map<String, dynamic> answer) async {
    final prefs = await _preferences();
    await prefs.setString('${_keysOf(userId)}$missionId', jsonEncode(answer));
  }

  Future<void> remove(String userId, String missionId) async =>
      (await _preferences()).remove('${_keysOf(userId)}$missionId');

  Future<void> removeAll(String userId) async {
    final prefs = await _preferences();
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith(_keysOf(userId))) await prefs.remove(key);
    }
  }
}
