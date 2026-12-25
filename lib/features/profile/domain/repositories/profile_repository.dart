import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

abstract interface class ProfileRepository {
  /// Loads the stored profile. Throws `NotFoundFailure` on first login.
  /// [username] and [email] come from the account, not the profile row.
  Future<UserProgress> getProfile({
    required String userId,
    required String username,
    required String email,
  });

  Future<void> createInitialProfile({
    required String userId,
    required String username,
  });

  /// 1-based position in the experience leaderboard: one more than the
  /// number of learners with more experience (ties share a rank).
  Future<int> getRank(int experience);

  Future<void> updateTotalPoints(String userId, int totalPoints);

  /// Adds to the stored XP instead of replacing it: XP also comes from class
  /// missions and the website.
  Future<void> addExperience(String userId, int xp);
  Future<void> updateTotalAIQuestions(String userId, int totalAIQuestions);
  Future<void> updateMissionCount(String userId, int nbMissions);
  Future<void> updateTotalFailures(String userId, int totalFailures);
  Future<void> updateElo(String userId, int elo);
  Future<void> updateBadges(
    String userId, {
    required Map<String, dynamic> badgesProgress,
    required List<String> earnedBadges,
  });
  Future<void> updateProgrammingLanguage(String userId, String language);
  Future<void> updateBio(String userId, String bio);
  Future<void> updateAvatarAndBio(String userId,
      {required String imageId, required String bio});

  /// Uploads the user's avatar image and returns its URL.
  Future<String> uploadAvatar(String userId, String filePath);
}
