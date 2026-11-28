import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

class LearningPath {
  LearningPath({
    required this.id,
    required this.language,
    required this.milestones,
    required this.concepts,
    required this.missions,
    required this.startedAt,
    required this.currentLevel,
    this.completedAt,
  });

  final String id;
  final String language;
  final List<LearningPathMilestone> milestones;
  final List<Concept> concepts;
  final List<Mission> missions;
  final DateTime startedAt;
  final DateTime? completedAt;
  final String currentLevel;

  int get totalConcepts => concepts.length;
  int get totalConceptsCompleted => concepts.where((c) => c.isCompleted).length;
  int get remainingConcepts => totalConcepts - totalConceptsCompleted;
  int get overallProgressPercentage =>
      totalConcepts > 0 ? (totalConceptsCompleted * 100 ~/ totalConcepts) : 0;
  int get completedPercentage => overallProgressPercentage;
  int get completedMilestones => milestones.where((m) => m.isCompleted).length;
  int get unlockedMilestones => milestones.where((m) => m.isUnlocked).length;
}
