import 'package:flutter/material.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/presentation/widgets/resource_browser.dart';

class CoursesScreen extends StatelessWidget {
  final String conceptId;
  final String conceptName;

  const CoursesScreen({
    super.key,
    required this.conceptId,
    required this.conceptName,
  });

  @override
  Widget build(BuildContext context) {
    return ResourceBrowser(
      title: 'Courses · $conceptName',
      heading: 'Courses & tutorials',
      subtitle: 'Learn by doing with interactive courses',
      icon: Icons.school_rounded,
      gradient: const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF22C55E), Color(0xFF14B8A6)]),
      noun: 'courses',
      types: const [
        ResourceType.tutorial,
        ResourceType.interactive,
        ResourceType.exercise,
        ResourceType.webinar
      ],
    );
  }
}
