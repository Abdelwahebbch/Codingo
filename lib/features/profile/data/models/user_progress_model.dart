import 'dart:convert';

import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

/// Maps `user_profiles` rows to [UserProgress].
abstract final class UserProgressModel {
  static UserProgress fromRow(
    DbRow row, {
    required String username,
    required String email,
  }) {
    final data = row.data;
    return UserProgress(
      progLanguage: data['progLanguage'] ?? 'not selected',
      username: username,
      email: email,
      experience: data['experience'],
      totalPoints: data['totalPoints'],
      earnedBadges: List<String>.from(data['earnedBadges'] ?? []),
      bio: data['bio'],
      imageId: data['imageId'],
      difficultySelected: data['difficulty'] ?? 'Intermediate',
      nbMissions: data['nbMission'] ?? 0,
      badgesProgress: data['badgesProgress'] != null
          ? jsonDecode(data['badgesProgress']) as Map<String, dynamic>
          : {},
      nbMissionCompletedWithoutHints:
          data['nbMissionCompletedWithoutHints'] ?? 0,
      totalFailures: data['totalFailures'] ?? 0,
      totalAIQuestions: data['totalAIQuestions'] ?? 0,
      elo: data['elo'],
    );
  }

  /// Initial row written on first login.
  static Map<String, dynamic> initialRow(String username) => {
        'progLanguage': 'not selected',
        'username': username,
        'experience': 500,
        'totalPoints': 10,
        'earnedBadges': [],
        'bio': '',
        'imageId': '',
        'difficulty': 'Intermediate',
        'nbMission': 0,
        'badgesProgress': jsonEncode(UserProgress.emptyBadgesProgress()),
        'nbMissionCompletedWithoutHints': 0,
        'totalFailures': 0,
        'totalAIQuestions': 0,
        'elo': 0,
      };
}
