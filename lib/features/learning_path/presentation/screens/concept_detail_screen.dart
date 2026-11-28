import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:pfe_test/features/missions/presentation/screens/mission_detail_screen.dart';

class ConceptDetailScreen extends StatefulWidget {
  final Concept concept;
  final LearningPath learningPath;

  const ConceptDetailScreen({
    super.key,
    required this.concept,
    required this.learningPath,
  });

  @override
  State<ConceptDetailScreen> createState() => _ConceptDetailScreenState();
}

class _ConceptDetailScreenState extends State<ConceptDetailScreen> {
  late bool _isBookmarked;

  @override
  void initState() {
    super.initState();
    _isBookmarked = false;
  }

  static const _difficultyColors = [
    Color(0xFF22C55E),
    Color(0xFFEAB308),
    Color(0xFFF97316),
    Color(0xFFEF4444),
    Color(0xFFA855F7),
  ];
  static const _difficultyLabels = [
    'Beginner',
    'Easy',
    'Medium',
    'Hard',
    'Expert'
  ];

  int get _difficultyIndex => (widget.concept.difficulty - 1).clamp(0, 4);

  List<Mission> get _missions => widget.learningPath.missions
      .where((m) => m.conceptId?.contains(widget.concept.id) ?? false)
      .toList();

  @override
  Widget build(BuildContext context) {
    final concept = widget.concept;
    final textTheme = context.theme.textTheme;
    final prerequisiteConcepts = widget.learningPath.concepts
        .where((c) => concept.prerequisites.contains(c.id))
        .toList();
    final missions = _missions;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 270,
            foregroundColor: Colors.white,
            backgroundColor: AppTheme.primaryColor,
            actions: [
              IconButton(
                tooltip: _isBookmarked ? 'Remove bookmark' : 'Bookmark',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (c, a) => ScaleTransition(
                      scale:
                          CurvedAnimation(parent: a, curve: Curves.elasticOut),
                      child: c),
                  child: Icon(
                    _isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    key: ValueKey(_isBookmarked),
                  ),
                ),
                onPressed: () => setState(() => _isBookmarked = !_isBookmarked),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.fadeTitle
              ],
              background: Container(
                decoration:
                    const BoxDecoration(gradient: AppTheme.brandGradient),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(concept.icon, style: const TextStyle(fontSize: 40)),
                    const SizedBox(height: 8),
                    Text(concept.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _HeaderChip(
                              icon: Icons.category_outlined,
                              label: concept.category),
                          _HeaderChip(
                              icon: Icons.signal_cellular_alt_rounded,
                              label: _difficultyLabels[_difficultyIndex],
                              dot: _difficultyColors[_difficultyIndex]),
                          _HeaderChip(
                              icon: Icons.schedule_rounded,
                              label: '${concept.estimatedHours}h'),
                        ].expand((w) => [w, const SizedBox(width: 8)]).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.list(children: [
              FadeSlideIn(
                child: ListenableBuilder(
                  listenable: context.read<ProgressProvider>(),
                  builder: (context, _) {
                    final value = concept.completionPercentage;
                    final color = concept.isCompleted
                        ? AppTheme.successColor
                        : AppTheme.primaryColor;
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text('Your progress',
                                    style: textTheme.titleMedium),
                              ),
                              Text('${(value * 100).round()}%',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                      color: color)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: value),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                  value: v, minHeight: 10, color: color),
                            ),
                          ),
                          if (concept.startedAt != null) ...[
                            const SizedBox(height: 14),
                            _buildProgressInfo('Started',
                                _formatDate(concept.startedAt!), '📅'),
                          ],
                          if (concept.completedAt != null) ...[
                            const SizedBox(height: 8),
                            _buildProgressInfo('Completed',
                                _formatDate(concept.completedAt!), '✅'),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Overview', style: textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(concept.description,
                        style: textTheme.bodyLarge?.copyWith(
                            height: 1.5,
                            color: context.colors.onSurfaceVariant)),
                  ],
                ),
              ),
              if (prerequisiteConcepts.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('Prerequisites', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                for (var i = 0; i < prerequisiteConcepts.length; i++)
                  FadeSlideIn.staggered(
                    index: i + 2,
                    child: _prerequisiteTile(prerequisiteConcepts[i]),
                  ),
              ],
              const SizedBox(height: 24),
              SectionHeader(
                'Practice missions',
                trailing: missions.isEmpty
                    ? null
                    : Pill(
                        label:
                            '${missions.where((m) => m.isCompleted).length}/${missions.length}',
                        icon: Icons.check_circle,
                        color: AppTheme.successColor),
              ),
              const SizedBox(height: 12),
              if (missions.isEmpty)
                const EmptyState(
                  icon: Icons.assignment_outlined,
                  title: 'No missions yet',
                  message: 'Missions for this concept will appear here.',
                )
              else
                for (var i = 0; i < missions.length; i++)
                  FadeSlideIn.staggered(
                    index: i + 3,
                    child: _missionTile(missions[i], context),
                  ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _prerequisiteTile(Concept concept) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderColor: concept.isCompleted
          ? AppTheme.successColor.withValues(alpha: 0.4)
          : null,
      child: Row(
        children: [
          Text(concept.icon, style: const TextStyle(fontSize: 24)),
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
          Icon(
            concept.isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: concept.isCompleted
                ? AppTheme.successColor
                : context.colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _missionTile(Mission mission, BuildContext context) {
    return ListenableBuilder(
      listenable: context.read<ProgressProvider>(),
      builder: (context, _) {
        final isCompleted = mission.isCompleted;
        final style = MissionTile.styleOf(mission.type);
        return AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          onTap: isCompleted
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MissionDetailScreen(
                          isLearningPath: true,
                          mission: mission,
                          concept: widget.concept,
                          learningPath: widget.learningPath),
                    ),
                  ),
          child: Row(
            children: [
              IconBadge(icon: style.icon, color: style.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(mission.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(isCompleted ? 'Completed' : style.label,
                        style: context.theme.textTheme.bodySmall),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: isCompleted
                    ? const Icon(Icons.check_circle_rounded,
                        key: ValueKey(true), color: AppTheme.successColor)
                    : Icon(Icons.arrow_forward_ios_rounded,
                        key: const ValueKey(false),
                        size: 16,
                        color: context.colors.onSurfaceVariant),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressInfo(String label, String value, String emoji) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: context.theme.textTheme.bodyMedium)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label, this.dot});
  final IconData icon;
  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            CircleAvatar(radius: 4, backgroundColor: dot),
            const SizedBox(width: 6),
          ] else ...[
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
