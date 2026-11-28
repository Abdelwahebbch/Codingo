import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';

/// Questions still to answer from [questionId] (inclusive), along the
/// longest remaining branch, so the step counter never runs past its total.
int remainingSteps(List<OnboardingQuestion> questions, String questionId) {
  final byId = {for (final q in questions) q.id: q};
  final memo = <String, int>{};

  int longest(String id, Set<String> visiting) {
    final cached = memo[id];
    if (cached != null) return cached;
    final question = byId[id];
    if (question == null || !visiting.add(id)) return 0; // missing or cycle
    var best = 0;
    for (final option in question.options) {
      final next = option.nextQuestionId;
      if (next != null) {
        final steps = longest(next, visiting);
        if (steps > best) best = steps;
      }
    }
    visiting.remove(id);
    return memo[id] = best + 1;
  }

  return longest(questionId, {});
}

/// A suggested first programming language and why.
class LanguageRecommendation {
  const LanguageRecommendation(this.language, this.reason);

  final String language;
  final String reason;
}

/// Suggests a language from the onboarding [answers] (question id → label).
///
/// The most specific answer wins: the project or role the user named, then
/// their area of interest, then their objective. Returns null when nothing
/// points to a language, so the user picks freely.
LanguageRecommendation? recommendLanguage(Map<String, dynamic> answers) {
  String? answer(String questionId) => answers[questionId]?.toString();

  const byProject = {
    'A website or web app': ('JavaScript', 'JavaScript runs every website'),
    'A mobile app': ('Dart', 'Dart powers Flutter, for Android and iOS apps'),
    'A game': ('C++', 'C++ is the language of most game engines'),
    'A tool that automates boring tasks': (
      'Python',
      'Python makes automation scripts quick to write'
    ),
    'A chatbot or AI-powered app': (
      'Python',
      'Python has the best AI and machine learning libraries'
    ),
  };
  const byRole = {
    'Front-end developer': ('JavaScript', 'front-end work is JavaScript'),
    'Back-end developer': ('Java', 'Java is widely used for back-end services'),
    'Full-stack developer': (
      'JavaScript',
      'JavaScript covers both front end and back end'
    ),
    'Mobile developer': (
      'Dart',
      'Dart and Flutter build apps for both platforms'
    ),
    'Data analyst / data scientist': (
      'Python',
      'Python is the standard for data work'
    ),
  };
  const byFocus = {
    'Web development': ('JavaScript', 'JavaScript runs every website'),
    'Mobile apps': ('Dart', 'Dart and Flutter build apps for both platforms'),
    'Data science & AI': ('Python', 'Python is the standard for data and AI'),
    'Game development': ('C++', 'C++ is the language of most game engines'),
    'Algorithms & problem solving': (
      'Python',
      'Python keeps the focus on the algorithm, not the syntax'
    ),
  };
  const byExam = {
    'Object-oriented programming': (
      'Java',
      'Java is built around objects and classes'
    ),
  };

  for (final (table, key) in [
    (byProject, answer('project_type')),
    (byRole, answer('career_target')),
    (byFocus, answer('focus_area')),
    (byExam, answer('exam_subject')),
  ]) {
    final match = table[key];
    if (match != null) return LanguageRecommendation(match.$1, match.$2);
  }

  final objective = answer('student_objective') ?? answer('student_objective_');
  final exam =
      answer('student_objective') == 'Exam Prep (Acing upcoming tests)';
  final beginner =
      objective != null && displayAnswer(objective) == 'Learn the basics';
  final careerUnsure =
      answer('career_target') == 'Not sure yet, help me choose';
  if (exam || beginner || careerUnsure) {
    return const LanguageRecommendation(
        'Python', 'Python is the easiest language to start with');
  }
  return null;
}
