import 'package:flutter/material.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/learning_path/presentation/widgets/resource_browser.dart';

class LearningResourcesScreen extends StatelessWidget {
  final String conceptId;
  final String conceptName;

  const LearningResourcesScreen({
    super.key,
    required this.conceptId,
    required this.conceptName,
  });

  @override
  Widget build(BuildContext context) {
    return ResourceBrowser(
      title: 'Resources · $conceptName',
      heading: 'Learning resources',
      subtitle: 'Videos, docs, exercises and more',
      icon: Icons.auto_stories_rounded,
      gradient: AppTheme.brandGradient,
      noun: 'resources',
      types: null,
    );
  }
}
