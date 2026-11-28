import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/utils/badge_catalog.dart';
import 'package:provider/provider.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = context.watch<ProgressProvider>().progress;
    final unlocked = progress.earnedBadges.toSet();

    return SafeArea(
      bottom: false,
      child: DefaultTabController(
        length: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Text('Achievements',
                  style: context.theme.textTheme.headlineMedium),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: context.colors.outlineVariant),
              ),
              child: const TabBar(
                tabs: [
                  Tab(text: 'All badges', height: 40),
                  Tab(text: 'Progress', height: 40)
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _BadgeGrid(unlocked: unlocked),
                  _ProgressList(progress: progress),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.unlocked});
  final Set<String> unlocked;

  @override
  Widget build(BuildContext context) {
    final count = badgeCatalog.where((b) => unlocked.contains(b.name)).length;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          sliver: SliverToBoxAdapter(
            child: FadeSlideIn(
              child: _SummaryCard(unlocked: count, total: badgeCatalog.length),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.8,
            ),
            itemCount: badgeCatalog.length,
            itemBuilder: (context, index) {
              final badge = badgeCatalog[index];
              return FadeSlideIn.staggered(
                index: index + 1,
                child: _BadgeCard(
                    badge: badge, isUnlocked: unlocked.contains(badge.name)),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.unlocked, required this.total});
  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      gradient: AppTheme.brandGradient,
      glowColor: AppTheme.primaryColor,
      padding: const EdgeInsets.all(20),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: total == 0 ? 0 : unlocked / total),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Row(
          children: [
            SizedBox(
              height: 72,
              width: 72,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  ),
                  const Icon(Icons.emoji_events_rounded,
                      size: 34, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${(value * total).round()} / $total',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800)),
                  Text('Badges unlocked',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge, required this.isUnlocked});
  final BadgeInfo badge;
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: isUnlocked ? badge.color.withValues(alpha: 0.6) : null,
      glowColor: isUnlocked ? badge.color.withValues(alpha: 0.5) : null,
      onTap: () => _showDetails(context),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isUnlocked
                      ? RadialGradient(colors: [
                          badge.color.withValues(alpha: 0.35),
                          badge.color.withValues(alpha: 0.08),
                        ])
                      : null,
                  color: isUnlocked
                      ? null
                      : context.colors.onSurfaceVariant.withValues(alpha: 0.1),
                ),
                child: Icon(badge.icon,
                    size: 36,
                    color: isUnlocked
                        ? badge.color
                        : context.colors.onSurfaceVariant
                            .withValues(alpha: 0.5)),
              ),
              if (!isUnlocked)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: context.colors.surfaceContainerHigh,
                    child: Icon(Icons.lock_rounded,
                        size: 12, color: context.colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            badge.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: isUnlocked ? null : context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          // Shrinks on small screens; the full text is in the details sheet.
          Flexible(
            child: Text(
              badge.description,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: IconBadge(
                  icon: badge.icon,
                  color: isUnlocked ? badge.color : Colors.grey,
                  size: 84),
            ),
            const SizedBox(height: 16),
            Text(badge.name, style: ctx.theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(badge.description,
                textAlign: TextAlign.center,
                style: ctx.theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Pill(
              label: isUnlocked ? 'Unlocked' : 'Locked',
              icon: isUnlocked ? Icons.check_circle : Icons.lock_rounded,
              color: isUnlocked ? AppTheme.successColor : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressList extends StatelessWidget {
  const _ProgressList({required this.progress});
  final UserProgress progress;

  static double _ratio(num? value, num target) =>
      ((value ?? 0) / target).clamp(0.0, 1.0).toDouble();

  Map<String, double> _computeProgress() {
    final counts = progress.badgesProgress;
    num count(String key) => (counts[key] as num?) ?? 0;
    final completedToday = progress.missions.where((m) => m.isCompleted).length;
    return {
      'Bug Hunter': _ratio(count('debug'), 10),
      'Code Ninja': _ratio(progress.nbMissionCompletedWithoutHints, 10),
      'Test Master': _ratio(count('test'), 20),
      'Fast Learner': progress.earnedBadges.contains('Fast Learner')
          ? 1
          : _ratio(completedToday, 5),
      'Architect': _ratio(count('ordering'), 10),
      'Clean Coder':
          (_ratio(count('complete'), 10) + _ratio(progress.totalFailures, 30)) /
              2,
      'Team Player': (_ratio(count('singleChoice'), 10) +
              _ratio(count('multipleChoice'), 10)) /
          2,
      'AI Whisperer': _ratio(progress.totalAIQuestions, 50),
    };
  }

  @override
  Widget build(BuildContext context) {
    final values = _computeProgress();
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      itemCount: badgeCatalog.length,
      itemBuilder: (context, index) {
        final badge = badgeCatalog[index];
        final value = values[badge.name] ?? 0;
        return FadeSlideIn.staggered(
          index: index,
          child: AppCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconBadge(icon: badge.icon, color: badge.color, size: 42),
                const SizedBox(width: 14),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: value),
                    duration: Duration(milliseconds: 900 + index * 80),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(badge.name,
                                  style: context.theme.textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                            ),
                            Text('${(v * 100).toInt()}%',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: value >= 1
                                        ? AppTheme.successColor
                                        : badge.color)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: v,
                            minHeight: 8,
                            color: value >= 1
                                ? AppTheme.successColor
                                : badge.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
