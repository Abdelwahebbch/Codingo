import 'dart:convert';

import 'package:pfe_test/core/error/appwrite_error_mapper.dart';
import 'package:pfe_test/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:pfe_test/features/profile/data/models/user_progress_model.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._remote);

  final ProfileRemoteDataSource _remote;

  Future<void> _update(String userId, Map<String, dynamic> data) =>
      guardAppwrite(() => _remote.update(userId, data));

  @override
  Future<UserProgress> getProfile({
    required String userId,
    required String username,
    required String email,
  }) {
    return guardAppwrite(() async {
      final row = await _remote.getProfileRow(userId);
      return UserProgressModel.fromRow(row, username: username, email: email);
    });
  }

  @override
  Future<void> createInitialProfile({
    required String userId,
    required String username,
  }) {
    return guardAppwrite(() => _remote.createProfileRow(
        userId, UserProgressModel.initialRow(username)));
  }

  @override
  Future<int> getRank(String userId) {
    return guardAppwrite(() async {
      final ids = await _remote.getLeaderboardIds();
      return ids.indexOf(userId) + 1;
    });
  }

  @override
  Future<void> updateTotalPoints(String userId, int totalPoints) =>
      _update(userId, {'totalPoints': totalPoints});

  @override
  Future<void> updateExperience(String userId, int experience) =>
      _update(userId, {'experience': experience});

  @override
  Future<void> updateTotalAIQuestions(String userId, int totalAIQuestions) =>
      _update(userId, {'totalAIQuestions': totalAIQuestions});

  @override
  Future<void> updateMissionCount(String userId, int nbMissions) =>
      _update(userId, {'nbMission': nbMissions});

  @override
  Future<void> updateTotalFailures(String userId, int totalFailures) =>
      _update(userId, {'totalFailures': totalFailures});

  @override
  Future<void> updateElo(String userId, int elo) =>
      _update(userId, {'elo': elo});

  @override
  Future<void> updateBadges(
    String userId, {
    required Map<String, dynamic> badgesProgress,
    required List<String> earnedBadges,
  }) {
    return _update(userId, {
      'badgesProgress': jsonEncode(badgesProgress),
      'earnedBadges': earnedBadges,
    });
  }

  @override
  Future<void> updateProgrammingLanguage(String userId, String language) =>
      _update(userId, {'progLanguage': language});

  @override
  Future<void> updateBio(String userId, String bio) =>
      _update(userId, {'bio': bio});

  @override
  Future<void> updateAvatarAndBio(String userId,
          {required String imageId, required String bio}) =>
      _update(userId, {'imageId': imageId, 'bio': bio});

  @override
  Future<String> uploadAvatar(String filePath) =>
      guardAppwrite(() => _remote.uploadAvatar(filePath));
}
