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

  /// The stored answer. A trailing "_" only keeps it unique across
  /// questions; use [text] to display it.
  final String label;

  String get text => displayAnswer(label);

  /// The question to show next, or `null` when this answer ends the flow.
  final String? nextQuestionId;
}

/// A stored answer as shown to the user (without the uniqueness "_").
String displayAnswer(String label) => label.replaceAll(RegExp(r'_+$'), '');
