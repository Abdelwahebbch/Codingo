import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';

abstract interface class OnboardingQuestionsRepository {
  List<OnboardingQuestion> getQuestions();
}
