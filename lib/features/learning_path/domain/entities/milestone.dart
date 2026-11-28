import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';

class LearningPathMilestone {
  LearningPathMilestone({
    required this.id,
    required this.title,
    required this.description,
    required this.conceptIds,
    required this.order,
    required this.icon,
    required this.concepts,
    this.isUnlocked = false,
    this.unlockedAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String description;

  /// Ids of the concepts in this milestone.
  final List<String> conceptIds;

  /// All concepts of the learning path; filtered by [conceptIds].
  final List<Concept> concepts;

  /// Position in the learning path.
  final int order;
  final bool isUnlocked;
  final String icon;
  final DateTime? unlockedAt;
  final DateTime? completedAt;

  List<Concept> get _ownConcepts =>
      concepts.where((c) => conceptIds.contains(c.id)).toList();

  double get completionPercentage {
    final own = _ownConcepts;
    if (own.isEmpty) return 0.0;
    return own.where((c) => c.isCompleted).length / own.length;
  }

  /// Note: a milestone without concepts divides 0 by 0 (NaN), which is
  /// never `>= 1`, so it counts as not completed.
  bool get isCompleted {
    final own = _ownConcepts;
    return own.where((c) => c.isCompleted).length / own.length >= 1;
  }
}
