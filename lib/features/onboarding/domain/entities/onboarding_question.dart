class OnboardingQuestion {
  const OnboardingQuestion({
    required this.id,
    required this.question,
    required this.options,
  });

  final String id;
  final String question;
  final List<OnboardingOption> options;
}

class OnboardingOption {
  const OnboardingOption({
    required this.id,
    required this.label,
    this.nextQuestionId,
  });

  final String id;
  final String label;

  /// The question to show next, or `null` when this answer ends the flow.
  final String? nextQuestionId;
}
