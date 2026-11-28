import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class Concept {
  Concept({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.estimatedHours,
    required this.prerequisites,
    required this.relatedMissionsIds,
    required this.icon,
    required this.relatedMissions,
    this.startedAt,
    this.completedAt,
  });

  final String id;
  final String name;
  final String description;

  /// For example "Variables", "Functions" or "OOP".
  final String category;

  /// 1 (easiest) to 5 (hardest).
  final int difficulty;
  final int estimatedHours;

  /// Ids of concepts that must be completed first.
  final List<String> prerequisites;
  final List<String> relatedMissionsIds;

  /// All missions of the learning path; filtered by [relatedMissionsIds].
  final List<Mission> relatedMissions;

  /// Emoji or icon name.
  final String icon;
  final DateTime? startedAt;
  final DateTime? completedAt;

  /// Missions that belong to this concept.
  List<Mission> get relatedMissionss =>
      relatedMissions.where((m) => relatedMissionsIds.contains(m.id)).toList();

  /// Share of this concept's missions that are completed (0–1).
  double get completionPercentage {
    final conceptMissions = relatedMissionss;
    if (conceptMissions.isEmpty) return 0.0;
    return conceptMissions.where((m) => m.isCompleted).length /
        conceptMissions.length;
  }

  bool get isCompleted => completionPercentage >= 1;
}
