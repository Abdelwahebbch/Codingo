import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/class_mission_screen.dart';
import 'package:pfe_test/features/classes/presentation/utils/class_texts.dart';
import 'package:pfe_test/features/classes/presentation/widgets/class_widgets.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:provider/provider.dart';

/// The missions of one class, by session.
class ClassScreen extends StatelessWidget {
  const ClassScreen({super.key, required this.classId});

  final String classId;

  Future<void> _leave(BuildContext context, SchoolClass info) async {
    final classes = context.read<ClassesProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Leave ${info.name}?'),
        content: const Text(
            'Your teacher no longer sees your name and work, and you no '
            'longer see its missions. Your results stay in the class totals, '
            'without your name. You keep your XP.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await classes.leave(classId);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text('You left ${info.name}.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(classErrorText(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassesProvider>();
    final view = provider.classById(classId);
    final info = view?.info;
    if (view == null || info == null || !view.isLoaded) {
      return Scaffold(
        appBar: AppBar(),
        body: provider.isOffline
            ? const EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'No connection',
                message: 'Your missions appear when it is back.')
            : view == null && provider.isLoaded
                ? const EmptyState(
                    icon: Icons.school_outlined,
                    title: 'You are not in this class')
                : const Center(child: CircularProgressIndicator()),
      );
    }

    final missions = view.missions!;
    return Scaffold(
      appBar: AppBar(
        title: Text(info.name),
        actions: [
          PopupMenuButton<void>(
            itemBuilder: (_) => [
              PopupMenuItem(
                  onTap: () => _leave(context, info),
                  child: const Text('Leave the class')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: provider.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text('Teacher: ${info.teacherName}',
                style: context.theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            ClassProgress(finished: view.finished, total: view.total),
            const SizedBox(height: 16),
            if (info.deleteAt != null)
              ClassNotice(
                icon: Icons.delete_outline_rounded,
                color: AppTheme.errorColor,
                text: 'This class has no teacher any more. The class and your '
                    'work in it will be deleted on '
                    '${formatDay(context, info.deleteAt!)}. You keep your XP.',
              )
            else if (info.isArchived)
              const ClassNotice(
                icon: Icons.inventory_2_outlined,
                text: 'Your teacher archived this class. You can read its '
                    'missions, but not answer them any more.',
              ),
            if (missions.isEmpty)
              const EmptyState(
                icon: Icons.rocket_launch_outlined,
                title: 'No missions yet',
                message: 'They appear here when your teacher publishes them.',
              ),
            for (final session in view.sessions!)
              if (missions.any((m) => m.sessionId == session.id)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 2),
                  child: SectionHeader(session.title),
                ),
                Text(formatDay(context, session.date),
                    style: context.theme.textTheme.bodySmall),
                const SizedBox(height: 10),
                for (final mission
                    in missions.where((m) => m.sessionId == session.id))
                  _MissionRow(key: ValueKey(mission.id), mission: mission),
              ],
          ],
        ),
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({super.key, required this.mission});

  final ClassMission mission;

  @override
  Widget build(BuildContext context) {
    final isUnsent =
        context.watch<ClassesProvider>().unsentAnswer(mission.id) != null;
    final style = MissionTile.styleOf(mission.type);
    final textTheme = context.theme.textTheme;
    final muted = context.colors.onSurfaceVariant;
    final due = mission.dueAt;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ClassMissionScreen(mission: mission)),
      ),
      child: Row(
        children: [
          IconBadge(icon: style.icon, color: style.color),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mission.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium),
                if (mission.conceptName.isNotEmpty)
                  Text(mission.conceptName, style: textTheme.bodySmall),
                if (due != null && !mission.isFinished)
                  Text('Due ${formatMoment(context, due)}',
                      style: textTheme.bodySmall),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  if (isUnsent)
                    const Pill(
                        label: 'Not sent',
                        icon: Icons.cloud_off_rounded,
                        color: AppTheme.errorColor),
                  if (mission.isSolved)
                    const Pill(
                        label: 'Solved',
                        icon: Icons.check_circle,
                        color: AppTheme.successColor)
                  else if (mission.isFinished)
                    Pill(
                        label: 'Answer seen',
                        icon: Icons.visibility_outlined,
                        color: muted)
                  else if (mission.isLate(DateTime.now()))
                    const Pill(
                        label: 'Late',
                        icon: Icons.schedule_rounded,
                        color: AppTheme.errorColor)
                  else if (mission.failed > 0)
                    Pill(
                        label: 'Started',
                        icon: Icons.replay_rounded,
                        color: muted)
                  else
                    Pill(
                        label: '${mission.points} XP',
                        icon: Icons.bolt,
                        color: AppTheme.accentColor),
                ]),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    );
  }
}
