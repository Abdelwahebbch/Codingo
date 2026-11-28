import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

<<<<<<< HEAD
enum MissionType {
  debug,
  complete,
  test,
  singleChoice,
  multipleChoice,
  ordering
}
=======
enum MissionType { debug, complete, test, singleChoice, multipleChoice, ordering }
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

class Mission {
  Mission({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.points,
    required this.difficulty,
    this.initialCode,
    this.conceptId,
    this.solution,
    this.options,
    this.correctOrder,
    this.isCompleted = false,
    this.nbFailed = 0,
    this.aiPointsUsed = 0,
    List<ChatMessage>? conversation,
    this.isSurrendered = false,
  }) : conversation = conversation ?? [];

  final String id;
  String? conceptId;
  final String title;
  final String description;
  final MissionType type;
  final int points;

  /// 1 (easiest) to 5 (hardest).
  final int difficulty;
  final String? initialCode;
  String? solution;
  final List<dynamic>? options;
  final List<dynamic>? correctOrder;
  bool isCompleted;
  int nbFailed;
  int aiPointsUsed;

  /// The AI tutor conversation about this mission.
  List<ChatMessage> conversation;
  bool isSurrendered;

  /// Whether the answer must be reviewed by the AI instead of compared
  /// against a stored solution.
  bool get needsAiReview =>
      type == MissionType.debug ||
      type == MissionType.complete ||
      (type == MissionType.test && solution == null);
}
