import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

class TutorRemoteDataSource {
  TutorRemoteDataSource(this._functions);

  final CloudFunctionsClient _functions;

  Future<String> askTutor({
    required UserProgress user,
    required Mission mission,
    required String question,
  }) async {
    final data = await _functions.post(CloudFunctionUrls.aiTutor, {
      'student_profile': {
        'name': user.username,
        'level': user.userLevel,
        'programming_language': user.progLanguage,
        'topic': mission.title,
      },
      'mission': {
        'title': mission.title,
        'description': mission.description,
        'type': mission.type.name,
        'initial_code': mission.initialCode,
      },
      'student_code_attempt': mission.solution,
      'student_question': question,
    });
    return data['response'] as String;
  }

  /// Returns the AI verdict list; its first element is whether the answer
  /// is correct.
  Future<List<dynamic>> checkAnswer({
    required UserProgress user,
    required Mission mission,
    required Object? answer,
  }) async {
    final decoded = await _functions.post(CloudFunctionUrls.checkAnswer, {
      'name': user.username,
      'student_profile': {
        'level': user.userLevel,
        'programming_language': user.progLanguage,
      },
      'mission': {
        'title': mission.title,
        'description': mission.description,
        'type': mission.type.name,
        'initial_code': mission.initialCode,
        'failed_time': mission.nbFailed,
      },
      'topic': mission.title,
      'student_code_attempt': answer,
    });
    return jsonDecode(decoded['response'] as String) as List<dynamic>;
  }

  Future<void> requestCustomMissions() async {
    final body = await _functions.get(CloudFunctionUrls.createCustomMissions);
    debugPrint(body);
  }
}
