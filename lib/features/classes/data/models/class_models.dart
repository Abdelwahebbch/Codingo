import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

DateTime? _time(Object? value) =>
    value is String ? DateTime.parse(value).toLocal() : null;

abstract final class SchoolClassModel {
  static SchoolClass fromRow(DbRow row) => SchoolClass(
        id: row.id,
        name: row.data['name'] as String,
        teacherName: row.data['teacherName'] as String? ?? '',
        language: row.data['language'] as String,
        isArchived: row.data['archived'] as bool? ?? false,
        deleteAt: _time(row.data['deleteAt']),
      );
}

abstract final class ClassSessionModel {
  static ClassSession fromRow(DbRow row) => ClassSession(
        id: row.id,
        title: row.data['title'] as String,
        // A plain day, such as 2027-01-10.
        date: DateTime.parse(row.data['date'] as String),
      );
}

abstract final class ClassPreviewModel {
  static ClassPreview fromMap(Map<String, dynamic> data) => ClassPreview(
        status: ClassCodeStatus.values.byName(data['status'] as String),
        classId: data['classId'] as String? ?? '',
        className: data['className'] as String? ?? '',
        teacherName: data['teacherName'] as String? ?? '',
        centreName: data['centreName'] as String? ?? '',
        language: data['language'] as String? ?? '',
        wasMember: data['wasMember'] as bool? ?? false,
      );
}

/// Maps rows of `class_assignments`.
abstract final class ClassMissionModel {
  static ClassMission fromRow(DbRow row) {
    final data = row.data;
    int number(String field) => (data[field] as num? ?? 0).toInt();
    return ClassMission(
      id: data['missionId'] as String,
      classId: data['classId'] as String,
      sessionId: data['sessionId'] as String,
      conceptName: data['conceptName'] as String? ?? '',
      title: data['title'] as String,
      description: data['description'] as String,
      type: MissionType.values.byName(data['type'] as String),
      difficulty: number('difficulty'),
      points: number('points'),
      initialCode: data['initialCode'] as String? ?? '',
      options: List<String>.from(data['options'] as List? ?? const []),
      hintCount: number('hintCount'),
      failed: number('failed'),
      hintsUsed: number('hintsUsed'),
      dueAt: _time(data['dueAt']),
      solvedAt: _time(data['solvedAt']),
      gaveUpAt: _time(data['gaveUpAt']),
      isWithdrawn: data['withdrawn'] as bool? ?? false,
    );
  }
}

abstract final class ClassSolutionModel {
  static ClassSolution fromMap(Map<String, dynamic> data) {
    List<String> list(String field) =>
        List<String>.from(data[field] as List? ?? const []);
    final code = data['sampleSolution'] as String? ?? '';
    final options = list('correctOptions');
    final order = list('correctOrder');
    final output = data['solution'] as String? ?? '';
    return ClassSolution(
      code: code,
      lines: code.isNotEmpty
          ? const []
          : options.isNotEmpty
              ? options
              : order.isNotEmpty
                  ? order
                  : [if (output.isNotEmpty) output],
      explanation: data['explanation'] as String? ?? '',
    );
  }
}

abstract final class AnswerResultModel {
  static AnswerResult fromMap(Map<String, dynamic> data) => AnswerResult(
        isCorrect: data['correct'] as bool,
        reason: data['reason'] as String? ?? '',
        explanation: data['explanation'] as String? ?? '',
        xp: (data['xp'] as num? ?? 0).toInt(),
        isXpCapped: data['isXpCapped'] as bool? ?? false,
      );
}

/// The form in which unsent answers are stored on the phone.
abstract final class PendingAnswerModel {
  static Map<String, dynamic> toMap(PendingAnswer answer) => {
        'attemptId': answer.attemptId,
        'classId': answer.classId,
        'missionId': answer.missionId,
        'missionTitle': answer.missionTitle,
        'answer': answer.answer,
        'activeSeconds': answer.activeSeconds,
      };

  static PendingAnswer fromMap(Map<String, dynamic> data) {
    final answer = data['answer'] as Object;
    return PendingAnswer(
      attemptId: data['attemptId'] as String,
      classId: data['classId'] as String,
      missionId: data['missionId'] as String,
      missionTitle: data['missionTitle'] as String,
      answer: answer is List ? List<String>.from(answer) : answer,
      activeSeconds: data['activeSeconds'] as int,
    );
  }
}
