/// Appwrite project configuration and resource identifiers.
abstract final class AppwriteConstants {
  static const String endpoint = 'https://fra.cloud.appwrite.io/v1';
  static const String projectId = '697295e70021593c3438';
  static const String databaseId = '6972adad002e2ba515f2';
  static const String avatarsBucketId = '69891b1d0012c9a7e862';
  static const String pushProviderId = '699bf106002c3fc1716f';

  /// Public view URL of an uploaded avatar.
  static String avatarUrl(String fileId) =>
      '$endpoint/storage/buckets/$avatarsBucketId/files/$fileId/view'
      '?project=$projectId&mode=admin';
}

/// Table identifiers in the Appwrite database.
abstract final class Tables {
  static const String userProfiles = 'user_profiles';
  static const String userGoals = 'user_goals';
  static const String missions = 'missions';
  static const String missionTemplates = 'mock_mission';
  static const String learningPaths = 'learnig_paths';
  static const String learningPathConcepts = 'learnig_path_concepts';
  static const String learningPathMilestones = 'learnig_path_milestones';
  static const String learningPathMissions = 'learning_path_missions';
  static const String party = 'party';
  static const String partyMember = 'party_member';
  static const String partyHistory = 'party_history';
  static const String quizzes = 'quizzes';
  static const String feedbacks = 'feedbacks';
}

/// URLs of the Appwrite cloud functions.
abstract final class CloudFunctionUrls {
<<<<<<< HEAD
  static const String aiTutor =
      'https://698a84430024b427a4a4.fra.appwrite.run/';
=======
  static const String aiTutor = 'https://698a84430024b427a4a4.fra.appwrite.run/';
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  static const String createCustomMissions =
      'https://6995ccc5002bc1b94906.fra.appwrite.run/';
  static const String createLearningPath =
      'https://69c8037600042b81ce1b.fra.appwrite.run/';
  static const String checkAnswer =
      'https://699266030015f5f27806.fra.appwrite.run/';
  static const String partyQuizzes =
      'https://69b606670033bd00ed26.fra.appwrite.run/';
  static const String conceptMissions =
      'https://69ce45470028a158ac46.fra.appwrite.run/';
}
