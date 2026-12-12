import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

import 'concept_detail_screen.dart';

class LearningPathScreen extends StatefulWidget {
  final LearningPath learningPath;

  const LearningPathScreen({
    super.key,
    required this.learningPath,
  });

  @override
  State<LearningPathScreen> createState() => _LearningPathScreenState();
}

class _LearningPathScreenState extends State<LearningPathScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _progressAnimationController;
  late Animation<double> _progressAnimation;
  late Listenable _allMissionsListenable;
  late double _shownProgress = _path.overallProgressPercentage / 100;

  LearningPath get _path => widget.learningPath;

  @override
  void initState() {
    super.initState();
    // Notifies whenever a mission's completion changes.
    _allMissionsListenable = context.read<ProgressProvider>();
    _allMissionsListenable.addListener(_updateProgressAnimation);

    _tabController = TabController(length: 3, vsync: this);
    _progressAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _progressAnimation = Tween<double>(
      begin: 0,
      end: _shownProgress,
    ).animate(CurvedAnimation(
      parent: _progressAnimationController,
      curve: Curves.easeOutCubic,
    ));
    _progressAnimationController.forward();
  }

  void _updateProgressAnimation() {
    final newValue = _path.overallProgressPercentage / 100;
    if (newValue == _shownProgress) return;
    _shownProgress = newValue;
    _progressAnimation = Tween<double>(
      begin: _progressAnimation.value,
      end: newValue,
    ).animate(CurvedAnimation(
      parent: _progressAnimationController,
      curve: Curves.easeOutCubic,
    ));
    _progressAnimationController
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _allMissionsListenable.removeListener(_updateProgressAnimation);
    _tabController.dispose();
    _progressAnimationController.dispose();
    super.dispose();
  }

  bool _isCompleted(String conceptId) =>
      _path.concepts.any((c) => c.id == conceptId && c.isCompleted);

  bool _prerequisitesMet(Concept concept) =>
      concept.prerequisites.every(_isCompleted);

  void _openConcept(Concept concept) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ConceptDetailScreen(concept: concept, learningPath: _path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${_path.language} path')),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: context.colors.outlineVariant),
            ),
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Overview', height: 40),
                Tab(text: 'Milestones', height: 40),
                Tab(text: 'Concepts', height: 40),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: _allMissionsListenable,
              builder: (context, _) => TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildMilestonesTab(),
                  _buildConceptsTab(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ overview

  Widget _buildOverviewTab() {
    final textTheme = context.theme.textTheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        FadeSlideIn(
          child: AppCard(
            gradient: AppTheme.brandGradient,
            glowColor: AppTheme.primaryColor,
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _progressAnimation,
                  builder: (context, _) => SizedBox(
                    width: 112,
                    height: 112,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: _progressAnimation.value,
                          strokeWidth: 10,
                          strokeCap: StrokeCap.round,
                          color: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                        ),
                        Center(
                          child: Text(
                            '${(_progressAnimation.value * 100).round()}%',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Overall progress',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      _heroStat('Completed', _path.totalConceptsCompleted),
                      _heroStat('Remaining', _path.remainingConcepts),
                      _heroStat('Total concepts', _path.totalConcepts),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        FadeSlideIn(
          delay: const Duration(milliseconds: 40),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.7,
            children: [
              _InfoTile(emoji: '🎓', label: 'Level', value: _path.currentLevel),
              _InfoTile(
                  emoji: '📅',
                  label: 'Started',
                  value: _formatDate(_path.startedAt)),
              _InfoTile(
                  emoji: '🏆',
                  label: 'Milestones done',
                  value:
                      '${_path.completedMilestones}/${_path.milestones.length}'),
              _InfoTile(
                  emoji: '🔓',
                  label: 'Unlocked',
                  value:
                      '${_path.unlockedMilestones}/${_path.milestones.length}'),
            ],
          ),
        ),
        if (_path.concepts.isNotEmpty) ...[
          const SizedBox(height: 24),
          FadeSlideIn(
            delay: const Duration(milliseconds: 80),
            child: Text('Next step', style: textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: _buildNextStepCard(),
          ),
        ],
      ],
    );
  }

  Widget _heroStat(String label, int value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
          ),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 600),
            builder: (context, v, _) => Text('$v',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _buildNextStepCard() {
    final nextConcept = _path.concepts.firstWhere(
      (c) => !c.isCompleted && _prerequisitesMet(c),
      orElse: () => _path.concepts.first,
    );
    return AppCard(
      onTap: () => _openConcept(nextConcept),
      padding: const EdgeInsets.all(18),
      borderColor: AppTheme.primaryColor.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _EmojiBadge(
                  emoji: nextConcept.icon, color: AppTheme.primaryColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CONTINUE LEARNING',
                        style: context.theme.textTheme.labelSmall?.copyWith(
                            color: AppTheme.accentColor,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w800)),
                    Text(nextConcept.name,
                        style: context.theme.textTheme.titleMedium),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.play_arrow_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(nextConcept.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          _AnimatedBar(value: nextConcept.completionPercentage),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- milestones

  Widget _buildMilestonesTab() {
    final milestones = _path.milestones;
    if (milestones.isEmpty) {
      return const EmptyState(
          icon: Icons.flag_outlined, title: 'No milestones yet');
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 28),
      itemCount: milestones.length,
      itemBuilder: (context, index) => FadeSlideIn.staggered(
        index: index,
        child: _buildMilestoneCard(milestones[index], index),
      ),
    );
  }

  Widget _buildMilestoneCard(LearningPathMilestone milestone, int index) {
    final isLocked =
        index == 0 ? false : !_path.milestones[index - 1].isCompleted;
    final isLast = index == _path.milestones.length - 1;
    final relatedConcepts = _path.concepts
        .where((c) => milestone.conceptIds.contains(c.id))
        .toList();
    final color = milestone.isCompleted
        ? AppTheme.successColor
        : isLocked
            ? context.colors.onSurfaceVariant
            : AppTheme.primaryColor;
    final textTheme = context.theme.textTheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline rail.
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: milestone.isCompleted || isLocked
                        ? null
                        : AppTheme.brandGradient,
                    color: milestone.isCompleted
                        ? AppTheme.successColor
                        : isLocked
                            ? context.colors.surfaceContainerHigh
                            : null,
                  ),
                  child: Icon(
                    milestone.isCompleted
                        ? Icons.check_rounded
                        : isLocked
                            ? Icons.lock_rounded
                            : Icons.play_arrow_rounded,
                    size: 18,
                    color: isLocked
                        ? context.colors.onSurfaceVariant
                        : Colors.white,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: milestone.isCompleted
                            ? AppTheme.successColor.withValues(alpha: 0.6)
                            : context.colors.outlineVariant,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Opacity(
              opacity: isLocked ? 0.6 : 1,
              child: AppCard(
                margin: const EdgeInsets.only(bottom: 16),
                borderColor: color.withValues(alpha: 0.4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(milestone.icon,
                            style: const TextStyle(fontSize: 28)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MILESTONE ${index + 1}',
                                  style: textTheme.labelSmall?.copyWith(
                                      color: color,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w800)),
                              Text(milestone.title,
                                  style: textTheme.titleMedium),
                            ],
                          ),
                        ),
                        Text(
                          '${(milestone.completionPercentage * 100).round()}%',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(milestone.description, style: textTheme.bodySmall),
                    const SizedBox(height: 12),
                    _AnimatedBar(
                        value: milestone.completionPercentage, color: color),
                    if (relatedConcepts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final concept in relatedConcepts)
                            Pill(
                              label: '${concept.icon} ${concept.name}',
                              icon: concept.isCompleted
                                  ? Icons.check_rounded
                                  : null,
                              color: concept.isCompleted
                                  ? AppTheme.successColor
                                  : AppTheme.primaryColor,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ concepts

  Widget _buildConceptsTab() {
    final concepts = _path.concepts;
    final completed = concepts.where((c) => c.isCompleted).toList();
    final inProgress = concepts
        .where((c) => !c.isCompleted && c.completionPercentage > 0)
        .toList();
    final notStarted = concepts
        .where((c) => !c.isCompleted && c.completionPercentage == 0)
        .toList();
    var index = 0;
    Widget section(
        String title, List<Concept> list, Color color, IconData icon) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 8),
                  Text(title,
                      style: context.theme.textTheme.titleMedium
                          ?.copyWith(color: color)),
                  const SizedBox(width: 8),
                  Pill(label: '${list.length}', color: color),
                ],
              ),
            ),
            for (final concept in list)
              FadeSlideIn.staggered(
                index: index++,
                child: _buildConceptTile(concept),
              ),
          ],
        ),
      );
    }

    if (concepts.isEmpty) {
      return const EmptyState(
          icon: Icons.lightbulb_outline, title: 'No concepts yet');
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        if (inProgress.isNotEmpty)
          section('In progress', inProgress, AppTheme.warningColor,
              Icons.timelapse_rounded),
        if (notStarted.isNotEmpty)
          section('Not started', notStarted, context.colors.onSurfaceVariant,
              Icons.radio_button_unchecked_rounded),
        if (completed.isNotEmpty)
          section('Completed', completed, AppTheme.successColor,
              Icons.check_circle_rounded),
      ],
    );
  }

  Widget _buildConceptTile(Concept concept) {
    final isLocked = concept.completionPercentage == 0 &&
        concept.prerequisites.isNotEmpty &&
        !_prerequisitesMet(concept);
    final color =
        concept.isCompleted ? AppTheme.successColor : AppTheme.primaryColor;

    return Opacity(
      opacity: isLocked ? 0.55 : 1,
      child: AppCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        onTap: isLocked ? null : () => _openConcept(concept),
        child: Column(
          children: [
            Row(
              children: [
                _EmojiBadge(emoji: concept.icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(concept.name,
                          style: context.theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(concept.category,
                          style: context.theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (isLocked)
                  Icon(Icons.lock_rounded,
                      size: 20, color: context.colors.onSurfaceVariant)
                else if (concept.isCompleted)
                  const Icon(Icons.check_circle_rounded,
                      size: 22, color: AppTheme.successColor)
                else
                  Text('${(concept.completionPercentage * 100).round()}%',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, color: color)),
              ],
            ),
            const SizedBox(height: 10),
            _AnimatedBar(value: concept.completionPercentage, color: color),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(
      {required this.emoji, required this.label, required this.value});
  final String emoji;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.textTheme.bodySmall),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A concept or milestone emoji on a tinted rounded square.
class _EmojiBadge extends StatelessWidget {
  const _EmojiBadge({required this.emoji, required this.color});
  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      width: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 22)),
    );
  }
}

/// A rounded progress bar that fills when first shown.
class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({required this.value, this.color = AppTheme.primaryColor});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.isNaN ? 0 : value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: v, minHeight: 7, color: color),
      ),
    );
  }
}
