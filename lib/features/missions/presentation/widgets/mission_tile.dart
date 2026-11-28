import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/presentation/screens/mission_detail_screen.dart';

class MissionTile extends StatelessWidget {
  const MissionTile({super.key, required this.mission});

  final Mission mission;

  static ({IconData icon, Color color, String label}) styleOf(
      MissionType type) {
    switch (type) {
      case MissionType.debug:
        return (
          icon: Icons.bug_report,
          color: const Color(0xFF22C55E),
          label: 'Debug'
        );
      case MissionType.complete:
        return (icon: Icons.code, color: AppTheme.primaryColor, label: 'Code');
      case MissionType.test:
        return (
          icon: Icons.checklist,
          color: const Color(0xFF3B82F6),
          label: 'Test'
        );
      case MissionType.multipleChoice:
        return (
          icon: Icons.rule,
          color: const Color(0xFFEC4899),
          label: 'Multi choice'
        );
      case MissionType.singleChoice:
        return (
          icon: Icons.quiz,
          color: const Color(0xFFFF9F1C),
          label: 'Quiz'
        );
      case MissionType.ordering:
        return (
          icon: Icons.reorder,
          color: const Color(0xFF14B8A6),
          label: 'Ordering'
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = mission.isCompleted;
    final isSurrendered = mission.isSurrendered;
    final isClosed = isComplete || isSurrendered;
    final style = styleOf(mission.type);
    final textTheme = context.theme.textTheme;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: isClosed ? 0.65 : 1,
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        onTap: isClosed
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MissionDetailScreen(
                        isLearningPath: false, mission: mission),
                  ),
                ),
        child: Row(
          children: [
            IconBadge(icon: style.icon, color: style.color, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mission.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      decoration:
                          isSurrendered ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mission.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                          label: '${mission.points} XP',
                          icon: Icons.bolt,
                          color: AppTheme.accentColor),
                      Pill(
                          label: 'Difficulty ${mission.difficulty}',
                          icon: Icons.local_fire_department,
                          color: AppTheme.warningColor),
                      Pill(label: style.label, color: style.color),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _StatusIcon(isComplete: isComplete, isSurrendered: isSurrendered),
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.isComplete, required this.isSurrendered});

  final bool isComplete;
  final bool isSurrendered;

  @override
  Widget build(BuildContext context) {
    final Widget icon;
    if (isSurrendered) {
      icon = const CircleAvatar(
        key: ValueKey('surrendered'),
        radius: 14,
        backgroundColor: AppTheme.errorColor,
        child: Icon(Icons.close, size: 16, color: Colors.white),
      );
    } else if (isComplete) {
      icon = const CircleAvatar(
        key: ValueKey('complete'),
        radius: 14,
        backgroundColor: AppTheme.successColor,
        child: Icon(Icons.check, size: 16, color: Colors.white),
      );
    } else {
      icon = Icon(Icons.arrow_forward_ios_rounded,
          key: const ValueKey('open'),
          size: 16,
          color: context.colors.onSurfaceVariant);
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.elasticOut),
        child: child,
      ),
      child: icon,
    );
  }
}
