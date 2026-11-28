import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/learning_path/presentation/screens/learning_path_screen.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/profile/presentation/widgets/rank_widget.dart';
import 'package:provider/provider.dart';

/// Level, XP progress, points and rank; opens the learning path on tap.
class ProgressCard extends StatelessWidget {
  const ProgressCard({super.key, required this.user});

  final UserProgress user;

  void _openLearningPath(BuildContext context) {
    final learningPath = context.read<ProgressProvider>().path;
    if (learningPath == null) {
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          icon: Icon(Icons.route_outlined),
          title: Text('No learning path yet'),
          content: Text(
              'Finish onboarding to generate your personal learning path.'),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => LearningPathScreen(learningPath: learningPath)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = user.progressToNextLevel.clamp(0.0, 1.0);
    return Pressable(
      onTap: () => _openLearningPath(context),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.brandGradient,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.4),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              // Decorative rings.
              const Positioned(
                right: -40,
                top: -50,
                child: _Ring(size: 170, opacity: 0.12),
              ),
              const Positioned(
                left: -30,
                bottom: -60,
                child: _Ring(size: 140, opacity: 0.08),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('LEVEL',
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.75),
                                      fontSize: 12,
                                      letterSpacing: 1.6,
                                      fontWeight: FontWeight.w700)),
                              TweenAnimationBuilder<int>(
                                tween: IntTween(begin: 1, end: user.userLevel),
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => Text(
                                  '$value',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 46,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _Chip(
                                child: TweenAnimationBuilder<int>(
                                  tween:
                                      IntTween(begin: 0, end: user.totalPoints),
                                  duration: const Duration(milliseconds: 1500),
                                  curve: Curves.easeOutQuart,
                                  builder: (context, value, _) => Text(
                                    '$value 💎',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            RankWidget(
                              elo: user.elo,
                              rank: user.rank,
                              showBar: false,
                              height: 64,
                              width: 64,
                            ),
                            const SizedBox(height: 6),
                            if (user.rank > 0)
                              _Chip(
                                child: Text('#${user.rank}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 1600),
                      curve: Curves.easeOutQuart,
                      builder: (context, value, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _GlowBar(value: value),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${(value * 100).toInt()}% to level ${user.userLevel + 1}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text('Learning path',
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: Colors.white.withValues(alpha: 0.85)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.opacity});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: Colors.white.withValues(alpha: opacity), width: 22),
      ),
    );
  }
}

class _GlowBar extends StatelessWidget {
  const _GlowBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.6),
                blurRadius: 8,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
