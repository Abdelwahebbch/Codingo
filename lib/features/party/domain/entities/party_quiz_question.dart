/// A question of a party game. The backend reveals the correct option once
/// the player has answered.
class PartyQuizQuestion {
  const PartyQuizQuestion({
    required this.question,
    required this.options,
    required this.category,
  });

  final String question;
  final List<dynamic> options;
  final String category;
}
