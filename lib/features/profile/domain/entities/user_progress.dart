import 'dart:math';

import 'package:pfe_test/features/missions/domain/entities/mission.dart';

/// The learner's profile and gamification state for the current session.
class UserProgress {
  UserProgress({
    required this.username,
    required this.progLanguage,
    this.experience = 0,
    this.totalPoints = 0,
    List<String>? earnedBadges,
    this.imageId = '',
    this.bio = '',
    this.email = '',
    this.difficultySelected = '',
    this.nbMissions = 0,
    this.rank = 0,
    List<Mission>? missions,
    Map<String, dynamic>? badgesProgress,
    List<String>? showingBadges,
    this.nbMissionCompletedWithoutHints = 0,
    this.totalFailures = 0,
    this.totalAIQuestions = 0,
    this.rate = 0,
    this.elo = 0,
  })  : earnedBadges = earnedBadges ?? [],
        missions = missions ?? [],
        badgesProgress = badgesProgress ?? emptyBadgesProgress(),
        showingBadges = showingBadges ?? [];

  /// A blank state used before the profile is loaded or after sign-out.
  factory UserProgress.empty() => UserProgress(
        username: '',
        progLanguage: 'not selected',
        difficultySelected: 'Intermediate',
      );

  static Map<String, dynamic> emptyBadgesProgress() => {
        'debug': 0,
        'complete': 0,
        'multipleChoice': 0,
        'ordering': 0,
        'singleChoice': 0,
        'test': 0,
      };

  String username;
  String progLanguage;
  int experience;
  int totalPoints;
  int rank;
  int nbMissions;
  List<String> earnedBadges;

  /// URL of the avatar, or empty.
  String imageId;
  String bio;
  String email;
  String difficultySelected;
  List<Mission> missions;

  /// Completed-mission count per mission type name.
  Map<String, dynamic> badgesProgress;

  /// Badges earned this session that the UI has not announced yet.
  List<String> showingBadges;
  int nbMissionCompletedWithoutHints;
  int totalFailures;
  int totalAIQuestions;

  /// Skill rating from 0 to 10.
  double rate;
  int elo;

  int get userLevel => max(1, sqrt(experience / 500).floor());

  double get progressToNextLevel {
    const baseXP = 500;
    final level = userLevel;
    final currentLevelXP = baseXP * level * level;
    final nextLevelXP = baseXP * (level + 1) * (level + 1);
    return (experience - currentLevelXP) / (nextLevelXP - currentLevelXP);
  }

  Mission? missionById(String id) {
    for (final mission in missions) {
      if (mission.id == id) return mission;
    }
    return null;
  }
}
