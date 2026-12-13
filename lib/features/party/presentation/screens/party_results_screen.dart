import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/party/presentation/utils/party_ui.dart';
import 'package:provider/provider.dart';

class PartyResultsScreen extends StatefulWidget {
  const PartyResultsScreen({super.key});

  @override
  State<PartyResultsScreen> createState() => _PartyResultsScreenState();
}

class _PartyResultsScreenState extends State<PartyResultsScreen>
    with TickerProviderStateMixin {
  late final PartyProvider _provider;
  List<PartyMember> _rankedMembers = [];
  late AnimationController _animationController;
  late AnimationController _confettiController;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<PartyProvider>(context, listen: false);
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 2600),
      vsync: this,
    );
    _loadResults();
  }

  @override
  void dispose() {
    // Stop polling if the user leaves before everyone has submitted.
    _provider.stopWaitingForResults();
    _animationController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    final progress = Provider.of<ProgressProvider>(context, listen: false);
    if (!_isLoading) setState(() => _isLoading = true);
    var failed = false;
    try {
      await _provider.updateMembersDetails();
    } catch (e) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _rankedMembers = _provider.ranking;
      _isLoading = false;
      _loadFailed = failed;
    });
    if (failed) return;

    final winners = _rankedMembers.winners;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _animationController.value = 1;
    } else {
      _animationController.forward();
      if (winners.isNotEmpty) _confettiController.forward();
    }

    if (_provider.isHost && _rankedMembers.isNotEmpty) {
      _provider.savePartyHistory(_rankedMembers).catchError((Object e) =>
          debugPrint('PartyResults - could not save the history: $e'));
    }
    for (final winner in winners) {
      if (winner.userId != _provider.currentUserId) continue;
      try {
        await progress.updateUserPoints(winner.score);
      } catch (e) {
        debugPrint('PartyResults - could not save the points: $e');
      }
    }
  }

  static String _joinNames(List<PartyMember> members) {
    final names = members.map((m) => m.username).toList();
    return '${names.take(names.length - 1).join(', ')} and ${names.last}';
  }

  Future<void> exit() async {
    if (_isLeaving) return;
    setState(() => _isLeaving = true);
    try {
      await _provider.leaveLobby();
    } catch (e) {
      debugPrint('PartyResults - leave failed: $e');
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
        (route) => false);
  }

  Future<void> _playAgain() async {
    try {
      await _provider.partyPlayAgain();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not restart the party. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const _WaitingForPlayers();
    if (_loadFailed) {
      return _ResultsFailed(
          onRetry: _loadResults, onLeave: exit, isLeaving: _isLeaving);
    }
    // The host may have left and passed the party on to this player.
    final isHost = context.select<PartyProvider, bool>((p) => p.isHost);
    final textTheme = context.theme.textTheme;
    final winners = _rankedMembers.winners;
    final iWon = winners.any((m) => m.userId == _provider.currentUserId);
    final avgScore = _rankedMembers.isEmpty
        ? 0
        : _rankedMembers.fold<int>(0, (sum, m) => sum + m.score) ~/
            _rankedMembers.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'To leave the party results, tap "Back to Home" at the bottom.'),
          ),
        );
      },
      child: Scaffold(
        body: Stack(
          children: [
            AmbientBackground(
              child: SafeArea(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    FadeSlideIn(
                      child: Column(
                        children: [
                          Text(iWon ? 'You won! 🏆' : 'Game finished! 🎉',
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          Text(
                            switch (winners) {
                              [] => 'Nobody scored this time',
                              [final winner] =>
                                '${winner.username} takes the crown',
                              _ => '${_joinNames(winners)} share the crown',
                            },
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_rankedMembers.isNotEmpty)
                      _Podium(
                        members: _rankedMembers.take(3).toList(),
                        animation: _animationController,
                        currentUserId: _provider.currentUserId,
                      ),
                    const SizedBox(height: 24),
                    if (_rankedMembers.length > 3) ...[
                      Text('Final rankings', style: textTheme.titleLarge),
                      const SizedBox(height: 12),
                      for (var i = 3; i < _rankedMembers.length; i++)
                        FadeSlideIn.staggered(
                          index: i,
                          step: const Duration(milliseconds: 60),
                          child: _RankRow(
                            position: _rankedMembers.placeOf(_rankedMembers[i]),
                            member: _rankedMembers[i],
                            isMe: _rankedMembers[i].userId ==
                                _provider.currentUserId,
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 250),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Row(
                          children: [
                            _Stat(
                                label: 'Players',
                                value: _rankedMembers.length,
                                icon: Icons.people_alt_rounded),
                            _Stat(
                                label: 'Avg score',
                                value: avgScore,
                                icon: Icons.insights_rounded),
                            _Stat(
                                label: 'Questions',
                                value: _rankedMembers.fold(
                                    0, (n, m) => math.max(n, m.totalAnswers)),
                                icon: Icons.quiz_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 300),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GradientButton(
                            label: 'BACK TO HOME',
                            icon: Icons.home_rounded,
                            isLoading: _isLeaving,
                            onPressed: exit,
                          ),
                          if (isHost) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _playAgain,
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('PLAY AGAIN'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _confettiController,
                    builder: (context, _) => _confettiController.isAnimating
                        ? CustomPaint(
                            painter:
                                _ConfettiPainter(_confettiController.value))
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the scores could not be loaded.
class _ResultsFailed extends StatelessWidget {
  const _ResultsFailed(
      {required this.onRetry, required this.onLeave, required this.isLeaving});

  final VoidCallback onRetry;
  final VoidCallback onLeave;
  final bool isLeaving;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const EmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Could not load the results',
                    message: 'Check your connection and try again.',
                  ),
                  GradientButton(
                    label: 'TRY AGAIN',
                    icon: Icons.refresh_rounded,
                    onPressed: isLeaving ? null : onRetry,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: isLeaving ? null : onLeave,
                    child: const Text('BACK TO HOME'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown while the provider polls for everyone's answers.
class _WaitingForPlayers extends StatelessWidget {
  const _WaitingForPlayers();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PartyProvider>();
    final members =
        provider.hasParty ? provider.party.members : <PartyMember>[];
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    height: 64,
                    width: 64,
                    child: CircularProgressIndicator(strokeWidth: 5),
                  ),
                  const SizedBox(height: 24),
                  Text('Waiting for other players…',
                      style: context.theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text('Results appear as soon as everyone has answered.',
                      textAlign: TextAlign.center,
                      style: context.theme.textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final m in members)
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Pill(
                            key: ValueKey('${m.userId}${m.isSubmit}'),
                            label: m.username,
                            icon: m.isSubmit
                                ? Icons.check_circle
                                : Icons.hourglass_top_rounded,
                            color: m.isSubmit
                                ? AppTheme.successColor
                                : AppTheme.warningColor,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top three on rising columns: 2nd, 1st, 3rd.
class _Podium extends StatelessWidget {
  const _Podium({
    required this.members,
    required this.animation,
    required this.currentUserId,
  });

  final List<PartyMember> members;
  final Animation<double> animation;
  final String currentUserId;

  static const _heights = [150.0, 110.0, 84.0];
  static const _colors = [
    Color(0xFFFFC53D),
    Color(0xFFC0C7D6),
    Color(0xFFE08A4F)
  ];
  static const _medals = ['🥇', '🥈', '🥉'];

  @override
  Widget build(BuildContext context) {
    final order = [1, 0, 2].where((i) => i < members.length).toList();
    // Players with the same score stand on the same step.
    int step(int i) => members.placeOf(members[i]) - 1;
    return SizedBox(
      height: 340,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final i in order)
            Expanded(
              child: _PodiumColumn(
                member: members[i],
                place: step(i),
                height: _heights[step(i)],
                color: _colors[step(i)],
                medal: _medals[step(i)],
                isMe: members[i].userId == currentUserId,
                // 3rd rises first, the winner last.
                animation: CurvedAnimation(
                  parent: animation,
                  curve: Interval(
                    [0.3, 0.15, 0.0][step(i)],
                    [0.3, 0.15, 0.0][step(i)] + 0.55,
                    curve: Curves.easeOutBack,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.member,
    required this.place,
    required this.height,
    required this.color,
    required this.medal,
    required this.isMe,
    required this.animation,
  });

  final PartyMember member;
  final int place;
  final double height;
  final Color color;
  final String medal;
  final bool isMe;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - t)),
                  child: Column(
                    children: [
                      if (place == 0)
                        Transform.scale(
                          scale: t.clamp(0.0, 1.2),
                          child:
                              const Text('👑', style: TextStyle(fontSize: 28)),
                        ),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                          boxShadow: [
                            BoxShadow(
                                color: color.withValues(alpha: 0.5),
                                blurRadius: 16)
                          ],
                        ),
                        child: CircleAvatar(
                          radius: place == 0 ? 30 : 24,
                          backgroundColor: context.colors.surface,
                          child: Text(initialOf(member.username),
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: place == 0 ? 22 : 18,
                                  color: context.colors.onSurface)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isMe ? 'You' : member.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text('${member.accuracy.toStringAsFixed(0)}% accuracy',
                          style: context.theme.textTheme.bodySmall
                              ?.copyWith(fontSize: 11)),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
              Container(
                height: height * t.clamp(0.0, 1.1),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [color, color.withValues(alpha: 0.55)],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                ),
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.only(top: 8),
                child: height * t > 50
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(medal, style: const TextStyle(fontSize: 22)),
                          Text(
                            '${(member.score * t.clamp(0.0, 1.0)).round()} pts',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                shadows: [
                                  Shadow(color: Colors.black26, blurRadius: 4)
                                ]),
                          ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow(
      {required this.position, required this.member, required this.isMe});

  final int position;
  final PartyMember member;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: isMe ? AppTheme.primaryColor : null,
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('$position',
                style: context.theme.textTheme.titleMedium
                    ?.copyWith(color: context.colors.onSurfaceVariant)),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.18),
            child: Text(initialOf(member.username),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppTheme.primaryColor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isMe ? '${member.username} (you)' : member.username,
                    style: context.theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text('Accuracy ${member.accuracy.toStringAsFixed(1)}%',
                    style: context.theme.textTheme.bodySmall),
              ],
            ),
          ),
          Pill(
              label: '${member.score} pts',
              color: AppTheme.primaryColor,
              icon: Icons.star_rounded),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppTheme.accentColor, size: 22),
          const SizedBox(height: 6),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text('$v',
                style: context.theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
          Text(label, style: context.theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// A one-shot burst of confetti falling from the top.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  static final _pieces = List.generate(70, (i) {
    final r = math.Random(i * 7919);
    return (
      x: r.nextDouble(),
      delay: r.nextDouble() * 0.35,
      speed: 0.55 + r.nextDouble() * 0.6,
      drift: (r.nextDouble() - 0.5) * 0.3,
      spin: (r.nextDouble() - 0.5) * 14,
      size: 5 + r.nextDouble() * 6,
      color: const [
        AppTheme.primaryColor,
        AppTheme.accentColor,
        AppTheme.warningColor,
        AppTheme.successColor,
        Color(0xFFEC4899),
      ][i % 5],
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in _pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + (size.height + 40) * local * p.speed;
      final x = size.width * (p.x + p.drift * local) +
          math.sin(local * 10 + p.x * 6) * 12;
      paint.color = p.color.withValues(alpha: (1 - local).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * local);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero, width: p.size, height: p.size * 0.5),
            const Radius.circular(1.5)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
