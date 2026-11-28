import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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
<<<<<<< HEAD

  LearningPath get _path => widget.learningPath;
=======
  int selectedTab = 0;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042

  @override
  void initState() {
    super.initState();
<<<<<<< HEAD
=======

    final allCompletedMissions =
        widget.learningPath.missions.where((m) => m.isCompleted).toList();
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    // Notifies whenever a mission's completion changes.
    _allMissionsListenable = context.read<ProgressProvider>();
    _allMissionsListenable.addListener(_updateProgressAnimation);

    _tabController = TabController(length: 3, vsync: this);
<<<<<<< HEAD
=======
    _tabController.addListener(() {
      setState(() {
        selectedTab = _tabController.index;
      });
    });

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    _progressAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _progressAnimation = Tween<double>(
      begin: 0,
<<<<<<< HEAD
      end: _path.overallProgressPercentage / 100,
    ).animate(CurvedAnimation(
      parent: _progressAnimationController,
      curve: Curves.easeOutCubic,
=======
      end: allCompletedMissions.length / widget.learningPath.missions.length,
    ).animate(CurvedAnimation(
      parent: _progressAnimationController,
      curve: Curves.easeOut,
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    ));
    _progressAnimationController.forward();
  }

  void _updateProgressAnimation() {
<<<<<<< HEAD
    final newValue = _path.overallProgressPercentage / 100;
=======
    final newValue = widget.learningPath.overallProgressPercentage / 100;
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    _progressAnimation = Tween<double>(
      begin: _progressAnimation.value,
      end: newValue,
    ).animate(CurvedAnimation(
      parent: _progressAnimationController,
<<<<<<< HEAD
      curve: Curves.easeOutCubic,
=======
      curve: Curves.easeOut,
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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

<<<<<<< HEAD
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
          delay: const Duration(milliseconds: 80),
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
            delay: const Duration(milliseconds: 160),
            child: Text('Next step', style: textTheme.titleLarge),
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            delay: const Duration(milliseconds: 200),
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
            duration: const Duration(milliseconds: 1000),
            builder: (context, v, _) => Text('$v',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
=======
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.learningPath.language} Learning Path'),
          backgroundColor: AppTheme.primaryColor,
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: const Color.fromARGB(255, 189, 175, 175),
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Milestones'),
              Tab(text: 'Concepts'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(),
            _buildMilestonesTab(),
            _buildConceptsTab(),
          ],
        ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      ),
    );
  }

<<<<<<< HEAD
  Widget _buildNextStepCard() {
    final nextConcept = _path.concepts.firstWhere(
      (c) => !c.isCompleted && _prerequisitesMet(c),
      orElse: () => _path.concepts.first,
    );
    return AppCard(
      onTap: () => _openConcept(nextConcept),
      padding: const EdgeInsets.all(18),
      borderColor: AppTheme.primaryColor.withValues(alpha: 0.5),
=======
  Widget _buildOverviewTab() {
    return ListenableBuilder(
      listenable: _allMissionsListenable,
      builder: (context, _) {
        return SingleChildScrollView(
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.primaryColor.withValues(alpha: .7),
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'Overall Progress',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 20),
                    AnimatedBuilder(
                        animation: _progressAnimation,
                        builder: (context, child) {
                          final displayPercentage =
                              (_progressAnimation.value * 100).toInt();
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 150,
                                height: 150,
                                child: CircularProgressIndicator(
                                  year2023: false,
                                  value: _progressAnimation.value,
                                  strokeWidth: 8,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.3),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$displayPercentage%',
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    'Complete',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          'Completed',
                          '${widget.learningPath.totalConceptsCompleted}',
                          Colors.white,
                        ),
                        _buildStatItem(
                          'Remaining',
                          '${widget.learningPath.remainingConcepts}',
                          Colors.white,
                        ),
                        _buildStatItem(
                          'Total',
                          '${widget.learningPath.totalConcepts}',
                          Colors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Learning Journey',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey.withValues(alpha: .2),
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildInfoRow(
                            'Current Level',
                            widget.learningPath.currentLevel,
                            '🎓',
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            'Started',
                            _formatDate(widget.learningPath.startedAt),
                            '📅',
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            'Milestones Completed',
                            '${widget.learningPath.completedMilestones}/${widget.learningPath.milestones.length}',
                            '🏆',
                          ),
                          const Divider(height: 16),
                          _buildInfoRow(
                            'Unlocked Milestones',
                            '${widget.learningPath.unlockedMilestones}/${widget.learningPath.milestones.length}',
                            '🔓',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next Steps',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    _buildNextStepCard(),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMilestonesTab() {
    return ListenableBuilder(
      listenable: _allMissionsListenable,
      builder: (context, _) {
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: widget.learningPath.milestones.length,
          itemBuilder: (context, index) {
            final milestone = widget.learningPath.milestones[index];
            return _buildMilestoneCard(milestone, index);
          },
        );
      },
    );
  }

  Widget _buildConceptsTab() {
    return ListenableBuilder(
      listenable: _allMissionsListenable,
      builder: (context, _) {
        final completedConcepts =
            widget.learningPath.concepts.where((c) => c.isCompleted).toList();
        final inProgressConcepts = widget.learningPath.concepts
            .where((c) => !c.isCompleted && c.completionPercentage > 0)
            .toList();
        final remainingConcepts = widget.learningPath.concepts.where((c) {
          return !c.isCompleted && c.completionPercentage == 0;
        }).toList();

        return SingleChildScrollView(
          child: Column(
            children: [
              if (completedConcepts.isNotEmpty)
                _buildConceptSection(
                  'Completed',
                  completedConcepts,
                  Colors.green,
                  '✅',
                ),
              if (inProgressConcepts.isNotEmpty)
                _buildConceptSection(
                  'In Progress',
                  inProgressConcepts,
                  Colors.orange,
                  '⏳',
                ),
              if (remainingConcepts.isNotEmpty)
                _buildConceptSection(
                  'Not Started',
                  remainingConcepts,
                  Colors.grey,
                  '🔒',
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConceptSection(
    String title,
    List<Concept> concepts,
    Color color,
    String emoji,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
<<<<<<< HEAD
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
=======
              Text(
                emoji,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  '${concepts.length}',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
              ),
            ],
          ),
          const SizedBox(height: 12),
<<<<<<< HEAD
          Text(nextConcept.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          _AnimatedBar(value: nextConcept.completionPercentage),
=======
          ...concepts.map((concept) => _buildConceptTile(concept)),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        ],
      ),
    );
  }

<<<<<<< HEAD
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
=======
  Widget _buildConceptTile(Concept concept) {
    final isLocked = concept.completionPercentage == 0 &&
        concept.prerequisites.isNotEmpty &&
        !concept.prerequisites.every((id) => widget.learningPath.concepts
            .firstWhere((c) => c.id == id)
            .isCompleted);

    return GestureDetector(
      onTap: !isLocked
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ConceptDetailScreen(
                    concept: concept,
                    learningPath: widget.learningPath,
                  ),
                ),
              );
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isLocked
                ? Colors.grey.withValues(alpha: 0.3)
                : AppTheme.primaryColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  concept.icon,
                  style: const TextStyle(fontSize: 24),
                ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
<<<<<<< HEAD
                      Text(concept.name,
                          style: context.theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(concept.category,
                          style: context.theme.textTheme.bodySmall),
=======
                      Text(
                        concept.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        concept.category,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                    ],
                  ),
                ),
                if (isLocked)
<<<<<<< HEAD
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
=======
                  const Icon(Icons.lock, size: 20, color: Colors.grey)
                else if (concept.isCompleted)
                  const Icon(Icons.check_circle, size: 20, color: Colors.green)
                else
                  Text(
                    '${(concept.completionPercentage * 100).round()}%',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: concept.completionPercentage,
                minHeight: 6,
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(
                  concept.isCompleted ? Colors.green : AppTheme.primaryColor,
                ),
              ),
            ),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          ],
        ),
      ),
    );
  }

<<<<<<< HEAD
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
=======
  Widget _buildMilestoneCard(LearningPathMilestone milestone, int index) {
    final isLocked = index == 0
        ? false
        : !widget.learningPath.milestones[index - 1].isCompleted;
    final relatedConcepts = widget.learningPath.concepts
        .where((c) => milestone.conceptIds.contains(c.id))
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: milestone.isCompleted
              ? Colors.green.withValues(alpha: 0.3)
              : isLocked
                  ? Colors.grey.withValues(alpha: 0.2)
                  : AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: milestone.isCompleted
                  ? Colors.green.withValues(alpha: 0.1)
                  : isLocked
                      ? Colors.grey.withValues(alpha: 0.1)
                      : AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      milestone.icon,
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Milestone ${index + 1}',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                          ),
                          Text(
                            milestone.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (milestone.isCompleted)
                      const Icon(Icons.check_circle,
                          color: Colors.green, size: 28)
                    else if (isLocked)
                      const Icon(Icons.lock, color: Colors.grey, size: 28)
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          '${(milestone.completionPercentage * 100).round()}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  milestone.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      '${(milestone.completionPercentage * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: milestone.completionPercentage,
                    minHeight: 8,
                    backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      milestone.isCompleted
                          ? Colors.green
                          : AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Concepts (${relatedConcepts.length})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: relatedConcepts
                      .map((concept) => Container(
                            decoration: BoxDecoration(
                              color: concept.isCompleted
                                  ? Colors.green.withValues(alpha: 0.2)
                                  : AppTheme.primaryColor
                                      .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(concept.icon),
                                const SizedBox(width: 4),
                                Text(
                                  concept.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        ],
      ),
    );
  }
<<<<<<< HEAD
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
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: v, minHeight: 7, color: color),
      ),
    );
  }
=======

  Widget _buildNextStepCard() {
    final nextConcept = widget.learningPath.concepts.firstWhere(
      (c) =>
          !c.isCompleted &&
          (c.prerequisites.isEmpty ||
              c.prerequisites.every((id) => widget.learningPath.concepts
                  .firstWhere((concept) => concept.id == id)
                  .isCompleted)),
      orElse: () => widget.learningPath.concepts.first,
    );

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConceptDetailScreen(
              concept: nextConcept,
              learningPath: widget.learningPath,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryColor,
              AppTheme.primaryColor.withValues(alpha: 0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  nextConcept.icon,
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Continue Learning',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        nextConcept.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward,
                  color: Colors.white,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              nextConcept.description,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.9),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, String emoji) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
        ),
      ],
    );
  }

  String _formatDate(DateTime? date) {
    return '${date!.day}/${date.month}/${date.year}';
  }
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
}
