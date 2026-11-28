import 'package:pfe_test/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';
import 'package:pfe_test/features/onboarding/domain/repositories/onboarding_questions_repository.dart';

class OnboardingQuestionsRepositoryImpl
    implements OnboardingQuestionsRepository {
  const OnboardingQuestionsRepositoryImpl(this._local);

  final OnboardingLocalDataSource _local;

  @override
  List<OnboardingQuestion> getQuestions() => _local.getQuestions();
}
