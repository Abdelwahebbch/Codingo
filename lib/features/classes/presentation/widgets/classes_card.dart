import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/classes_screen.dart';
import 'package:provider/provider.dart';

/// The way to the classes on the home tab.
class ClassesCard extends StatelessWidget {
  const ClassesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final classes = context.watch<ClassesProvider>();
    final unsent = classes.unsentAnswers.length;
    final open = classes.openMissions;
    final String text;
    if (unsent > 0) {
      text = unsent == 1
          ? '1 answer not sent yet'
          : '$unsent answers not sent yet';
    } else if (classes.classes.isEmpty) {
      text = 'Join the class of your training centre';
    } else {
      text = switch (open) {
        0 => 'No mission left to do',
        1 => '1 mission to do',
        _ => '$open missions to do',
      };
    }
    return AppCard(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ClassesScreen())),
      child: Row(
        children: [
          IconBadge(
              icon: unsent > 0 ? Icons.cloud_off_rounded : Icons.school_rounded,
              color: unsent > 0 ? AppTheme.errorColor : AppTheme.primaryColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('My classes', style: context.theme.textTheme.titleMedium),
                Text(text, style: context.theme.textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: context.colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
