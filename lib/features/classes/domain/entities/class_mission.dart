import 'package:pfe_test/features/missions/domain/entities/mission.dart';

/// A student's own copy of a class mission. It never holds the answer: the
/// server grades it.
class ClassMission {
  const ClassMission({
    required this.id,
    required this.classId,
    required this.sessionId,
    required this.conceptName,
    required this.title,
    required this.description,
    required this.type,
    required this.difficulty,
    required this.points,
    required this.initialCode,
    required this.options,
    required this.hintCount,
    required this.failed,
    required this.hintsUsed,
    this.dueAt,
    this.solvedAt,
    this.gaveUpAt,
    this.isWithdrawn = false,
  });

  final String id;
  final String classId;
  final String sessionId;
  final String conceptName;
  final String title;
  final String description;
  final MissionType type;
  final int difficulty;
  final int points;

  /// Empty when there is no code.
  final String initialCode;
  final List<String> options;
  final int hintCount;

  /// Wrong answers so far.
  final int failed;
  final int hintsUsed;
  final DateTime? dueAt;
  final DateTime? solvedAt;
  final DateTime? gaveUpAt;

  /// Taken back by the teacher; it no longer counts.
  final bool isWithdrawn;

  bool get isSolved => solvedAt != null;
  bool get isFinished => isSolved || gaveUpAt != null;

  /// Code is graded by an AI, which can be wrong.
  bool get isCode => type == MissionType.debug || type == MissionType.complete;

  bool isLate(DateTime now) =>
      !isFinished && dueAt != null && now.isAfter(dueAt!);

  /// For the widgets shared with the player's own missions.
  Mission toMission() => Mission(
        id: id,
        title: title,
        description: description,
        type: type,
        points: points,
        difficulty: difficulty,
        initialCode: initialCode.isEmpty && !isCode ? null : initialCode,
        options: options,
        nbFailed: failed,
        isCompleted: isSolved,
        isSurrendered: gaveUpAt != null,
      );
}

/// The answer of a mission, shown after a success or after giving up.
class ClassSolution {
  const ClassSolution(
      {required this.code, required this.lines, required this.explanation});

  /// A correct program, for code missions.
  final String code;

  /// The correct options, the right order or the expected output.
  final List<String> lines;
  final String explanation;
}
