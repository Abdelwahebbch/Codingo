import 'package:pfe_test/core/constants/backend_constants.dart';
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
    final data = await _functions.call(CloudFunctions.askTutor, {
      'student': _student(user),
      'mission': _mission(mission),
      'attempt': mission.solution,
      'question': question,
    });
    return data['response'] as String;
  }

  /// Returns whether the AI considers [answer] correct.
  Future<bool> checkAnswer({
    required UserProgress user,
    required Mission mission,
    required Object? answer,
  }) async {
    final data = await _functions.call(CloudFunctions.checkAnswer, {
      'student': _student(user),
      'mission': _mission(mission),
      'answer': '${answer ?? ''}',
    });
    return data['isCorrect'] as bool;
  }

  static Map<String, dynamic> _student(UserProgress user) => {
        'name': user.username,
        'level': user.userLevel,
        'language': user.progLanguage,
      };

  static Map<String, dynamic> _mission(Mission mission) => {
        'title': mission.title,
        'description': mission.description,
        'type': mission.type.name,
        'initialCode': mission.initialCode,
      };
}
