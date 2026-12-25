/// An answer on its way to the server. It is stored on the phone before it
/// is sent, and until the server has it.
class PendingAnswer {
  const PendingAnswer({
    required this.attemptId,
    required this.classId,
    required this.missionId,
    required this.missionTitle,
    required this.answer,
    required this.activeSeconds,
  });

  /// The same for every try to send it, so it counts only once.
  final String attemptId;
  final String classId;
  final String missionId;
  final String missionTitle;

  /// A `String`, or a `List<String>` for several options or an order.
  final Object answer;
  final int activeSeconds;

  String get text =>
      answer is List ? (answer as List).join('\n') : answer as String;
}

/// The server's verdict on an answer.
class AnswerResult {
  const AnswerResult({
    required this.isCorrect,
    this.reason = '',
    this.explanation = '',
    this.xp = 0,
    this.isXpCapped = false,
  });

  final bool isCorrect;

  /// What goes wrong, when the AI graded it.
  final String reason;

  /// Why the answer is right, once it is.
  final String explanation;
  final int xp;

  /// They earned less than the mission gives: the daily maximum is reached.
  final bool isXpCapped;
}
