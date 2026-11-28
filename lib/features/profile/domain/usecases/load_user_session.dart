import 'dart:developer' as developer;

import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/repositories/learning_path_repository.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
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

    progress
      ..rank = await _profile.getRank(p.userId)
      ..missions = await _missions.getDailyMissions(p.userId);

    final Map<String, dynamic> goals;
    try {
      final userGoals = await _goals.getGoals(p.userId);
      progress.rate = userGoals.rate;
      goals = userGoals.answers;
    } on NotFoundFailure {
      developer.log('LoadUserSession - no goals, sending to onboarding');
      return UserSession(progress: progress, isFirstLogin: true);
    }

    LearningPath? learningPath;
    try {
      learningPath = await _learningPaths.getLearningPath(p.userId);
    } on NotFoundFailure {
      developer.log('LoadUserSession - no learning path yet, requesting one');
      _learningPaths
          .requestGeneration(
              userId: p.userId, language: progress.progLanguage, goals: goals)
          .catchError((Object e) =>
              developer.log('LoadUserSession - learning path request failed: $e'));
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
