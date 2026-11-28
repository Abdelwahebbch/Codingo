import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/missions/domain/services/mission_scoring.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/repositories/profile_repository.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';

class CheckMissionAnswerParams {
  const CheckMissionAnswerParams(
      {required this.user, required this.mission, required this.answer});
  final UserProgress user;
  final Mission mission;
  final Object? answer;
}

/// Grades an answer, locally when the mission has a stored solution and
/// through the AI otherwise (see [Mission.needsAiReview]).
class CheckMissionAnswer implements UseCase<bool, CheckMissionAnswerParams> {
  const CheckMissionAnswer(this._tutor);
  final TutorRepository _tutor;

  @override
  Future<bool> call(CheckMissionAnswerParams p) async {
    if (p.mission.needsAiReview) {
      return _tutor.reviewAnswer(
          user: p.user, mission: p.mission, answer: p.answer);
    }
    return MissionScoring.isCorrectLocally(p.mission, p.answer);
  }
}

class AskTutorParams {
  const AskTutorParams(
      {required this.user, required this.mission, required this.question});
  final UserProgress user;
  final Mission mission;
  final String question;
}

class AskTutor implements UseCase<String, AskTutorParams> {
  const AskTutor(this._tutor);
  final TutorRepository _tutor;

  @override
<<<<<<< HEAD
  Future<String> call(AskTutorParams p) =>
      _tutor.askTutor(user: p.user, mission: p.mission, question: p.question);
=======
  Future<String> call(AskTutorParams p) => _tutor.askTutor(
      user: p.user, mission: p.mission, question: p.question);
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
}

class MissionParams extends ProgressParams {
  const MissionParams(
      {required super.userId, required super.user, required this.missionId});
  final String missionId;
}

/// Records one AI hint: counts it on the mission and the profile, and
/// costs one point.
class UseAiHint implements UseCase<void, MissionParams> {
  const UseAiHint(this._missions, this._profile, this._addPoints);
  final MissionRepository _missions;
  final ProfileRepository _profile;
  final AddPoints _addPoints;

  @override
  Future<void> call(MissionParams p) async {
    var previous = 0;
    for (final m in p.user.missions.where((m) => m.id == p.missionId)) {
      previous = m.aiPointsUsed;
      m.aiPointsUsed = previous + 1;
    }
    p.user.totalAIQuestions += 1;
    await _missions.updateAiPointsUsed(p.missionId, previous + 1);
    await _profile.updateTotalAIQuestions(p.userId, p.user.totalAIQuestions);
    await _addPoints(
        AddPointsParams(userId: p.userId, user: p.user, points: -1));
  }
}

class AppendConversationMessageParams {
  const AppendConversationMessageParams(
      {required this.mission, required this.message});
  final Mission mission;
  final ChatMessage message;
}

class AppendConversationMessage
    implements UseCase<void, AppendConversationMessageParams> {
  const AppendConversationMessage(this._missions);
  final MissionRepository _missions;

  @override
  Future<void> call(AppendConversationMessageParams p) async {
    p.mission.conversation.add(p.message);
    await _missions.updateConversation(p.mission.id, p.mission.conversation);
  }
}

class CompleteMissionParams extends MissionParams {
  const CompleteMissionParams({
    required super.userId,
    required super.user,
    required super.missionId,
    required this.rate,
    this.solution,
  });

  /// Performance rate from [MissionScoring.performanceRate].
  final double rate;

  /// The learner's code or output to store, if any.
  final String? solution;
}

/// Marks a daily mission solved, updates the mission count, skill rating
/// and badges.
class CompleteMission implements UseCase<void, CompleteMissionParams> {
  const CompleteMission(
      this._missions, this._profile, this._updateRating, this._awardBadges);
  final MissionRepository _missions;
  final ProfileRepository _profile;
  final UpdateSkillRating _updateRating;
  final AwardBadges _awardBadges;

  @override
  Future<void> call(CompleteMissionParams p) async {
    await _missions.markCompleted(p.missionId,
        rate: p.rate, solution: p.solution);
    p.user.nbMissions += 1;
    await _profile.updateMissionCount(p.userId, p.user.nbMissions);

    final mission = p.user.missionById(p.missionId);
    if (mission == null) {
      throw StateError('Mission ${p.missionId} is not a daily mission');
    }
    mission.isCompleted = true;

    // Solved missions do not count their points towards the rating update.
    await _updateRating(UpdateSkillRatingParams(
      userId: p.userId,
      user: p.user,
      missionDifficulty: mission.difficulty,
      missionPoints: 0,
      score: p.rate,
    ));
    await _awardBadges(AwardBadgesParams(
        userId: p.userId, user: p.user, missionType: mission.type.name));
  }
}

class SurrenderMission implements UseCase<void, MissionParams> {
  const SurrenderMission(this._missions, this._updateRating);
  final MissionRepository _missions;
  final UpdateSkillRating _updateRating;

  @override
  Future<void> call(MissionParams p) async {
    await _missions.markSurrendered(p.missionId);
    final mission = p.user.missionById(p.missionId);
    mission?.isSurrendered = true;
    await _updateRating(UpdateSkillRatingParams(
      userId: p.userId,
      user: p.user,
      missionDifficulty: mission?.difficulty ?? 0,
      missionPoints: mission?.points ?? 0,
      score: 0,
    ));
  }
}

/// Counts a wrong answer on a daily mission.
class RecordMissionFailure implements UseCase<void, MissionParams> {
  const RecordMissionFailure(this._missions, this._profile);
  final MissionRepository _missions;
  final ProfileRepository _profile;

  @override
  Future<void> call(MissionParams p) async {
<<<<<<< HEAD
    final mission =
        p.user.missions.firstWhere((m) => m.id.contains(p.missionId));
=======
    final mission = p.user.missions.firstWhere((m) => m.id.contains(p.missionId));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    mission.nbFailed += 1;
    await _missions.updateFailures(p.missionId, mission.nbFailed);
    // Kept from the original implementation: the profile's total is set to
    // this mission's failure count rather than incremented.
    await _profile.updateTotalFailures(p.userId, mission.nbFailed);
  }
}
