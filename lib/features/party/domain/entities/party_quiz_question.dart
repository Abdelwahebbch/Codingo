class PartyQuizQuestion {
  const PartyQuizQuestion({
    required this.question,
    required this.options,
    required this.correct,
    required this.category,
  });

  final String question;
  final List<dynamic> options;

  /// Index of the correct option.
  final int correct;
  final String category;
}
