import 'package:pfe_test/core/usecase/usecase.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/mission_repository.dart';
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/goals_repository.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/onboarding_questions_repository.dart';

/// Synchronous: the questionnaire ships with the app.
class GetOnboardingQuestions {
  const GetOnboardingQuestions(this._repository);
  final OnboardingQuestionsRepository _repository;

  List<OnboardingQuestion> call() => _repository.getQuestions();
}

class CompleteOnboardingParams {
  const CompleteOnboardingParams({
    required this.userId,
    required this.username,
    required this.answers,
    required this.language,
    this.startDate,
    this.endDate,
  });
  final String userId;
  final String username;
  final Map<String, String> answers;
  final String language;
  final DateTime? startDate;
  final DateTime? endDate;
}

/// Saves the onboarding answers, creates the first missions from the
/// templates for the user's journey, and returns today's missions.
class CompleteOnboarding
    implements UseCase<List<Mission>, CompleteOnboardingParams> {
  const CompleteOnboarding(this._goals, this._missions);
  final GoalsRepository _goals;
  final MissionRepository _missions;

  @override
  Future<List<Mission>> call(CompleteOnboardingParams p) async {
    await _goals.createGoals(
      userId: p.userId,
      username: p.username,
      answers: p.answers,
      startDate: p.startDate,
      endDate: p.endDate,
    );
    await _missions.createMissionsFromTemplates(
      userId: p.userId,
      journey: p.answers['journey'].toString(),
      language: p.language,
    );
    return _missions.getDailyMissions(p.userId);
  }
}

class UpdateUserGoalsParams {
  const UpdateUserGoalsParams({required this.userId, required this.answers});
  final String userId;
  final Map<String, String> answers;
}

class UpdateUserGoals implements UseCase<void, UpdateUserGoalsParams> {
  const UpdateUserGoals(this._goals);
  final GoalsRepository _goals;

  @override
  Future<void> call(UpdateUserGoalsParams p) =>
      _goals.updateAnswers(p.userId, p.answers);
}

class UpdateEducationPeriodParams {
  const UpdateEducationPeriodParams(
      {required this.userId, this.startDate, this.endDate});
  final String userId;
  final DateTime? startDate;
  final DateTime? endDate;
}

class UpdateEducationPeriod
    implements UseCase<void, UpdateEducationPeriodParams> {
  const UpdateEducationPeriod(this._goals);
  final GoalsRepository _goals;

  @override
  Future<void> call(UpdateEducationPeriodParams p) =>
      _goals.updateEducationPeriod(p.userId, p.startDate, p.endDate);
}
