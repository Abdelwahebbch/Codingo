/// Firestore collection names.
abstract final class Tables {
  static const String userProfiles = 'user_profiles';
  static const String userGoals = 'user_goals';
  static const String userDevices = 'user_devices';
  static const String missions = 'missions';
  static const String missionTemplates = 'mission_templates';
  static const String learningPaths = 'learning_paths';
  static const String learningPathConcepts = 'learning_path_concepts';
  static const String learningPathMilestones = 'learning_path_milestones';
  static const String learningPathMissions = 'learning_path_missions';
  static const String party = 'party';
  static const String partyMember = 'party_member';
  static const String partyHistory = 'party_history';
  static const String quizzes = 'quizzes';
  static const String feedbacks = 'feedbacks';
  static const String centreMembers = 'centre_members';
  static const String classes = 'classes';
  static const String classMembers = 'class_members';
  static const String classSessions = 'class_sessions';
  static const String classAssignments = 'class_assignments';
  static const String classConversations = 'class_conversations';
}

/// Cloud Functions, implemented in `functions/index.js`.
abstract final class CloudFunctions {
  /// Must match the region set in `functions/index.js`.
  static const String region = 'europe-west3';

  static const String askTutor = 'askTutor';
  static const String checkAnswer = 'checkAnswer';
  static const String createDailyMissions = 'createDailyMissions';
  static const String createLearningPath = 'createLearningPath';
  static const String createConceptMissions = 'createConceptMissions';
  static const String createParty = 'createParty';
  static const String joinParty = 'joinParty';
  static const String leaveParty = 'leaveParty';
  static const String kickPartyPlayer = 'kickPartyPlayer';
  static const String startPartyGame = 'startPartyGame';
  static const String answerPartyQuestion = 'answerPartyQuestion';
  static const String finishPartyGame = 'finishPartyGame';
  static const String deleteAccount = 'deleteAccount';
  static const String previewClass = 'previewClass';
  static const String joinClass = 'joinClass';
  static const String leaveClass = 'leaveClass';
  static const String startClassMission = 'startClassMission';
  static const String answerClassMission = 'answerClassMission';
  static const String takeClassHint = 'takeClassHint';
  static const String giveUpClassMission = 'giveUpClassMission';
  static const String askClassTutor = 'askClassTutor';
  static const String registerDevice = 'registerDevice';
}
