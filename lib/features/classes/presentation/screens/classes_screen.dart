import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/screens/class_screen.dart';
import 'package:pfe_test/features/classes/presentation/screens/join_class_screen.dart';
import 'package:pfe_test/features/classes/presentation/widgets/class_widgets.dart';
import 'package:provider/provider.dart';

/// All classes of the student.
class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassesProvider>();
    final classes = provider.classes.where((view) => view.info != null);
    return Scaffold(
      appBar: AppBar(title: const Text('My classes')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: GradientButton(
            label: 'JOIN A CLASS',
            icon: Icons.add_rounded,
            onPressed: () => _open(context, const JoinClassScreen()),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: provider.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (provider.isOffline)
              const ClassNotice(
                  icon: Icons.wifi_off_rounded,
                  text: 'No connection. Your classes appear when it is back.'),
            for (final answer in provider.unsentAnswers)
              UnsentAnswerCard(key: ValueKey(answer.missionId), answer: answer),
            if (classes.isEmpty && provider.isLoaded)
              const EmptyState(
                icon: Icons.school_outlined,
                title: 'You are in no class yet',
                message: 'Your teacher gives you a code or a QR code to join.',
              )
            else if (classes.isEmpty && !provider.isOffline)
              const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator())),
            for (final view in classes)
              AppCard(
                key: ValueKey(view.id),
                margin: const EdgeInsets.only(bottom: 12),
                onTap: () => _open(context, ClassScreen(classId: view.id)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(view.info!.name,
                              style: context.theme.textTheme.titleMedium),
                        ),
                        if (view.info!.isArchived)
                          Pill(
                              label: 'Archived',
                              icon: Icons.inventory_2_outlined,
                              color: context.colors.onSurfaceVariant),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${view.info!.teacherName}, ${view.info!.language}',
                        style: context.theme.textTheme.bodySmall),
                    if (view.missions != null) ...[
                      const SizedBox(height: 12),
                      ClassProgress(finished: view.finished, total: view.total),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
