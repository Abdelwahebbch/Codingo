import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';
import 'package:pfe_test/features/profile/domain/services/badge_rules.dart';
import 'package:pfe_test/features/profile/domain/services/skill_rating.dart';

/// Identifies whose progress a use case changes. [user] is updated in place
/// so the presentation layer sees the new values immediately.
class ProgressParams {
  const ProgressParams({required this.userId, required this.user});
  final String userId;
  final UserProgress user;
}

class AddPointsParams extends ProgressParams {
  const AddPointsParams(
      {required super.userId, required super.user, required this.points});

  /// May be negative.
  final int points;
}

class AddPoints implements UseCase<void, AddPointsParams> {
  const AddPoints(this._profile);
  final ProfileRepository _profile;

  @override
  Future<void> call(AddPointsParams p) async {
    p.user.totalPoints += p.points;
    await _profile.updateTotalPoints(p.userId, p.user.totalPoints);
  }
}

class AddExperience implements UseCase<void, AddPointsParams> {
  const AddExperience(this._profile);
  final ProfileRepository _profile;

  @override
  Future<void> call(AddPointsParams p) async {
    p.user.experience += p.points;
    await _profile.updateExperience(p.userId, p.user.experience);
  }
}

class UpdateSkillRatingParams extends ProgressParams {
  const UpdateSkillRatingParams({
    required super.userId,
    required super.user,
    required this.missionDifficulty,
    required this.missionPoints,
    required this.score,
  });
  final int missionDifficulty;
  final int missionPoints;

  /// Performance rate (0–1) when solved, 0 when surrendered.
  final double score;
}

class UpdateSkillRating implements UseCase<void, UpdateSkillRatingParams> {
  const UpdateSkillRating(this._profile, this._goals);
  final ProfileRepository _profile;
  final GoalsRepository _goals;

  @override
  Future<void> call(UpdateSkillRatingParams p) async {
    final result = SkillRating.update(
      currentRate: p.user.rate,
      currentElo: p.user.elo,
      missionDifficulty: p.missionDifficulty,
      missionPoints: p.missionPoints,
      score: p.score,
    );
    p.user
      ..rate = result.rate
      ..elo = result.elo;
    await Future.wait([
      _goals.updateRate(p.userId, result.rate),
      _profile.updateElo(p.userId, result.elo),
    ]);
  }
}

class AwardBadgesParams extends ProgressParams {
  const AwardBadgesParams(
      {required super.userId, required super.user, required this.missionType});

  /// Type name of the mission just completed.
  final String missionType;
}

/// Counts the completed mission towards its badge and awards any badge the
/// user now qualifies for (each new badge gives bonus points).
class AwardBadges implements UseCase<void, AwardBadgesParams> {
  const AwardBadges(this._profile, this._addPoints);
  final ProfileRepository _profile;
  final AddPoints _addPoints;

  @override
  Future<void> call(AwardBadgesParams p) async {
    final user = p.user;
    user.badgesProgress[p.missionType] =
        (user.badgesProgress[p.missionType] as num? ?? 0) + 1;

    for (final badge in BadgeRules.qualifyingBadges(user)) {
      if (user.earnedBadges.contains(badge)) continue;
      user.earnedBadges.add(badge);
      user.showingBadges.add(badge);
      await _addPoints(AddPointsParams(
          userId: p.userId, user: user, points: BadgeRules.pointsPerBadge));
    }

    await _profile.updateBadges(
      p.userId,
      badgesProgress: user.badgesProgress,
      earnedBadges: user.earnedBadges,
    );
  }
}

class UpdateProfileParams extends ProgressParams {
  const UpdateProfileParams({
    required super.userId,
    required super.user,
    required this.imagePath,
    required this.username,
    required this.bio,
  });

  /// Local path of a new avatar, or empty to keep the current one.
  final String imagePath;
  final String username;
  final String bio;
}

class UpdateProfile implements UseCase<void, UpdateProfileParams> {
  const UpdateProfile(this._profile);
  final ProfileRepository _profile;

  @override
  Future<void> call(UpdateProfileParams p) async {
    if (p.imagePath.isNotEmpty) {
      final imageId = await _profile.uploadAvatar(p.userId, p.imagePath);
      await _profile.updateAvatarAndBio(p.userId, imageId: imageId, bio: p.bio);
      p.user.imageId = imageId;
    } else {
      await _profile.updateBio(p.userId, p.bio);
    }
    p.user
      ..bio = p.bio
      ..username = p.username;
  }
}

class UpdateProgrammingLanguageParams extends ProgressParams {
  const UpdateProgrammingLanguageParams(
      {required super.userId, required super.user, required this.language});
  final String language;
}

class UpdateProgrammingLanguage
    implements UseCase<void, UpdateProgrammingLanguageParams> {
  const UpdateProgrammingLanguage(this._profile);
  final ProfileRepository _profile;

  @override
  Future<void> call(UpdateProgrammingLanguageParams p) async {
    await _profile.updateProgrammingLanguage(p.userId, p.language);
    p.user.progLanguage = p.language;
  }
}
