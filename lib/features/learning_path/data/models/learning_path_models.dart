import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

DateTime? _parseDate(Object? value) =>
    value != null ? DateTime.parse(value as String) : null;

abstract final class ConceptModel {
  static Concept fromRow(DbRow row, List<Mission> missions) {
    final json = row.data;
    return Concept(
      id: row.id,
      name: json['name'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      difficulty: json['difficulty'] as int,
      estimatedHours: json['estimatedHours'] as int,
      prerequisites: List<String>.from(json['prerequisites'] as List? ?? []),
      relatedMissionsIds:
          List<String>.from(json['relatedMissions'] as List? ?? []),
      icon: json['icon'] as String,
      startedAt: _parseDate(json['startedAt']),
      completedAt: _parseDate(json['completedAt']),
      relatedMissions: missions,
    );
  }

  static Map<String, dynamic> progressUpdate(Concept concept) => {
        'isCompleted': concept.isCompleted,
        'completionPercentage': concept.completionPercentage,
        'startedAt': concept.startedAt?.toIso8601String(),
        'completedAt': concept.completedAt?.toIso8601String(),
      };
}

abstract final class MilestoneModel {
  static LearningPathMilestone fromRow(DbRow row, List<Concept> concepts) {
    final json = row.data;
    return LearningPathMilestone(
      id: row.id,
      title: json['title'] as String,
      description: json['description'] as String,
      conceptIds: List<String>.from(json['conceptIds'] as List? ?? []),
      order: json['order'] as int,
      isUnlocked: json['isUnlocked'] as bool? ?? false,
      icon: json['icon'] as String,
      unlockedAt: _parseDate(json['unlockedAt']),
      completedAt: _parseDate(json['completedAt']),
      concepts: concepts,
    );
  }

  static Map<String, dynamic> progressUpdate(LearningPathMilestone m) => {
        'isUnlocked': m.isUnlocked,
        'isCompleted': m.isCompleted,
        'completionPercentage': m.completionPercentage,
        'completedAt': m.completedAt?.toIso8601String(),
      };
}
