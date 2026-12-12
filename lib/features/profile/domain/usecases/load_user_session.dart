import 'dart:developer' as developer;

import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/onboarding/domain/entities/user_goals.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';

class LoadUserSessionParams {
  const LoadUserSessionParams({
    required this.userId,
    required this.username,
    required this.email,
  });
  final String userId;
  final String username;
  final String email;
}

/// Everything the app needs about the signed-in learner.
class UserSession {
  const UserSession({
    required this.progress,
    required this.isFirstLogin,
    this.goals,
    this.learningPath,
  });

  final UserProgress progress;

  /// True until the user has a profile and completed onboarding.
  final bool isFirstLogin;
  final Map<String, dynamic>? goals;
  final LearningPath? learningPath;
}

/// Loads the profile, rank, today's missions, goals and learning path.
/// Creates the profile on first login and requests a learning path when
/// none exists yet.
class LoadUserSession implements UseCase<UserSession, LoadUserSessionParams> {
  const LoadUserSession(
      this._profile, this._missions, this._goals, this._learningPaths);

  final ProfileRepository _profile;
  final MissionRepository _missions;
  final GoalsRepository _goals;
  final LearningPathRepository _learningPaths;

  @override
  Future<UserSession> call(LoadUserSessionParams p) async {
    // These need nothing from the profile: start them right away. Errors are
    // handled where they are awaited, or do not matter on a first login.
    final goalsRequest = _goals.getGoals(p.userId).then<UserGoals?>((g) => g,
        onError: (Object e) => e is NotFoundFailure ? null : throw e)
      ..ignore();
    final learningPathRequest = _learningPaths.getLearningPath(p.userId)
      ..ignore();

    final UserProgress progress;
    try {
      progress = await _profile.getProfile(
          userId: p.userId, username: p.username, email: p.email);
    } on NotFoundFailure {
      developer.log('LoadUserSession - no profile, first login');
      await _profile.createInitialProfile(
          userId: p.userId, username: p.username);
      return UserSession(progress: UserProgress.empty(), isFirstLogin: true);
    }

    // The rank depends on the profile, and loading missions may create them
    // from it. Future.wait rethrows the first original error.
    final results = await Future.wait<Object?>([
      _profile.getRank(progress.experience),
      _missions.getDailyMissions(p.userId),
      goalsRequest,
    ]);
    final userGoals = results[2] as UserGoals?;
    progress
      ..rank = results[0] as int
      ..missions = results[1] as List<Mission>;

    if (userGoals == null) {
      developer.log('LoadUserSession - no goals, sending to onboarding');
      return UserSession(progress: progress, isFirstLogin: true);
    }
    progress.rate = userGoals.rate;
    final Map<String, dynamic> goals = userGoals.answers;

    LearningPath? learningPath;
    try {
      learningPath = await learningPathRequest;
    } on NotFoundFailure {
      developer.log('LoadUserSession - no learning path yet, requesting one');
      _learningPaths
          .requestGeneration(language: progress.progLanguage, goals: goals)
          .catchError((Object e) => developer
              .log('LoadUserSession - learning path request failed: $e'));
    } on Failure catch (e) {
      developer.log('LoadUserSession - could not load learning path: $e');
    }

    return UserSession(
      progress: progress,
      isFirstLogin: false,
      goals: goals,
      learningPath: learningPath,
    );
  }
}
