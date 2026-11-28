import 'package:flutter/material.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';

extension LearningResourceColors on LearningResource {
  Color get difficultyColor => difficulty.color;
}

extension DifficultyLevelColors on DifficultyLevel {
  Color get color {
    switch (this) {
      case DifficultyLevel.beginner:
        return const Color(0xFF22C55E);
      case DifficultyLevel.intermediate:
        return const Color(0xFFEAB308);
      case DifficultyLevel.advanced:
        return const Color(0xFFF97316);
      case DifficultyLevel.expert:
        return const Color(0xFFEF4444);
    }
  }
}
