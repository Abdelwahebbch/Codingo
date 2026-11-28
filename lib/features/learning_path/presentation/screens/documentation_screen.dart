import 'package:flutter/material.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';
import 'package:pfe_test/features/learning_path/presentation/widgets/resource_browser.dart';

class DocumentationScreen extends StatelessWidget {
  final String conceptId;
  final String conceptName;

  const DocumentationScreen({
    super.key,
    required this.conceptId,
    required this.conceptName,
  });

  @override
  Widget build(BuildContext context) {
    return ResourceBrowser(
      title: 'Docs · $conceptName',
      heading: 'Documentation',
      subtitle: 'Official guides and API references',
      icon: Icons.menu_book_rounded,
      gradient: AppTheme.accentGradient,
      noun: 'documentation resources',
      types: const [ResourceType.documentation],
    );
  }
}
