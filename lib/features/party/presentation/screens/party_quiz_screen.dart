import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/animations/pressable.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:provider/provider.dart';
import 'party_results_screen.dart';

class PartyQuizScreen extends StatefulWidget {
  final List<PartyQuizQuestion> questions;
  const PartyQuizScreen({
    super.key,
    required this.questions,
  });

  @override
  State<PartyQuizScreen> createState() => _PartyQuizScreenState();
}

class _PartyQuizScreenState extends State<PartyQuizScreen> {
  late final PartyProvider _provider;
  late final Party _party;

  /// Rounds follow the clock rather than count ticks: ticks stop while the
  /// app is in the background, which would leave the player behind.
  late final DateTime _startedAt;
  int _currentRound = 1;
  int _timeRemaining = Party.answerTime.inSeconds;
  int? _selectedIndex;
  Timer? _timer;

  /// The correct option, known once the player's answer is locked in.
  int? _correct;

  /// The answer could not be sent. It is sent again at the end.
  bool _checkFailed = false;

  int get _totalRounds => widget.questions.length;
  bool get _isTimeUp => _timeRemaining == 0;
  bool get _answered => _selectedIndex != null || _isTimeUp;
  bool get _revealed => _isTimeUp && _correct != null;

  PartyQuizQuestion get _currentQuestion => widget.questions[_currentRound - 1];

  String get _status {
    if (!_answered) return 'Pick an answer';
    if (!_isTimeUp) return 'Answer locked in. Waiting for the timer…';
    if (_checkFailed) return 'No connection. Your answer will count later.';
    if (!_revealed) return 'Checking…';
    return _selectedIndex == _correct
        ? 'Correct! +10 points'
        : 'Next question coming up…';
  }

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<PartyProvider>(context, listen: false);
    _party = _provider.party;
    _startedAt = clock.now();
    // After the first frame: resetting notifies listeners, which is not
    // allowed while this screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _provider.beginGame(_totalRounds);
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick() {
    final roundTime = Party.answerTime + Party.revealTime;
    final elapsed =
        math.max(0, clock.now().difference(_startedAt).inMilliseconds);
    final round = elapsed ~/ roundTime.inMilliseconds + 1;
    if (round > _totalRounds) {
      _timer?.cancel();
      _finish();
      return;
    }
    final inRound = elapsed % roundTime.inMilliseconds;
    final left = Party.answerTime.inMilliseconds - inRound;
    final wasTimeUp = _isTimeUp && round == _currentRound;
    setState(() {
      if (round != _currentRound) {
        _currentRound = round;
        _selectedIndex = null;
        _correct = null;
        _checkFailed = false;
      }
      _timeRemaining = math.max(0, (left / 1000).ceil());
    });
    if (_isTimeUp && !wasTimeUp && _selectedIndex == null) _sendAnswer(null);
  }

  /// Players answer at their own pace, but rounds end together when the
  /// timer runs out, so everyone stays on the same question.
  void _selectAnswer(int index) {
    if (_answered) return;
    setState(() => _selectedIndex = index);
    _sendAnswer(index);
  }

  Future<void> _sendAnswer(int? index) async {
    final round = _currentRound;
    int? correct;
    try {
      correct = await _provider.answer(round, index);
    } catch (e) {
      debugPrint('PartyQuiz - answer failed: $e');
    }
    if (!mounted || round != _currentRound) return;
    setState(() {
      _correct = correct;
      _checkFailed = correct == null;
    });
  }

  Future<void> _finish() async {
    try {
      await _provider.finishGame();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not send your score. Results may be '
                'incomplete.')));
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const PartyResultsScreen()),
    );
  }

  Future<void> _leave() async {
    _timer?.cancel();
    try {
      await _provider.leaveLobby();
    } catch (e) {
      debugPrint('PartyQuiz - leave failed: $e');
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const DashboardScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = _currentQuestion;
    final textTheme = context.theme.textTheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('To leave the quiz, tap the close button at the top.'),
          ),
        );
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Leave quiz',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _leave,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_party.partyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium),
                          Text('Round $_currentRound of $_totalRounds',
                              style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Pill(
                      label: '${_party.memberCount}/${_party.maxMembers}',
                      icon: Icons.people_alt_rounded,
                      color: AppTheme.accentColor,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _RoundProgress(current: _currentRound, total: _totalRounds),
                const SizedBox(height: 20),
                Center(
                  child: _CountdownRing(
                      seconds: _timeRemaining,
                      total: Party.answerTime.inSeconds),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final incoming =
                          child.key == ValueKey<int>(_currentRound);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(incoming ? 0.25 : -0.25, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey<int>(_currentRound),
                      child: _buildQuestion(question),
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    key: ValueKey(_status),
                    _status,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _revealed && _selectedIndex == _correct
                          ? AppTheme.successColor
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestion(PartyQuizQuestion question) {
    final textTheme = context.theme.textTheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Pill(
              label: question.category,
              icon: Icons.local_offer_outlined,
              color: AppTheme.accentColor),
        ),
        const SizedBox(height: 12),
        Text(question.question, style: textTheme.headlineSmall),
        const SizedBox(height: 22),
        for (var index = 0; index < question.options.length; index++)
          FadeSlideIn.staggered(
            index: index + 1,
            child: _OptionTile(
              letter: String.fromCharCode(65 + index),
              text: question.options[index].toString(),
              isSelected: _selectedIndex == index,
              isCorrect: index == _correct,
              revealed: _revealed,
              enabled: !_answered,
              onTap: () => _selectAnswer(index),
            ),
          ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.text,
    required this.isSelected,
    required this.isCorrect,
    required this.revealed,
    required this.enabled,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool isSelected;
  final bool isCorrect;
  final bool revealed;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color accent = AppTheme.primaryColor;
    Color background = context.colors.surface;
    Color border = context.colors.outlineVariant;
    if (revealed && isCorrect) {
      accent = AppTheme.successColor;
      background = AppTheme.successColor.withValues(alpha: 0.15);
      border = AppTheme.successColor;
    } else if (revealed && isSelected) {
      accent = AppTheme.errorColor;
      background = AppTheme.errorColor.withValues(alpha: 0.15);
      border = AppTheme.errorColor;
    } else if (isSelected) {
      background = AppTheme.primaryColor.withValues(alpha: 0.16);
      border = AppTheme.primaryColor;
    }
    final faded = revealed && !isCorrect && !isSelected;

    return Pressable(
      enabled: enabled,
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: faded ? 0.5 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
                color: border,
                width: isSelected || (revealed && isCorrect) ? 2 : 1),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected || (revealed && isCorrect)
                      ? accent
                      : accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  letter,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: isSelected || (revealed && isCorrect)
                        ? Colors.white
                        : accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(text,
                    style: context.theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w500)),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, a) => ScaleTransition(
                    scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
                    child: child),
                child: revealed && (isCorrect || isSelected)
                    ? Icon(
                        isCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        key: ValueKey(isCorrect),
                        color: accent,
                      )
                    : isSelected
                        ? const Icon(Icons.lock_rounded,
                            key: ValueKey('locked'),
                            size: 18,
                            color: AppTheme.primaryColor)
                        : const SizedBox(key: ValueKey('none'), width: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One segment per round; finished rounds are filled.
class _RoundProgress extends StatelessWidget {
  const _RoundProgress({required this.current, required this.total});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= total; i++) ...[
          if (i > 1) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              height: 6,
              decoration: BoxDecoration(
                gradient: i <= current ? AppTheme.brandGradient : null,
                color:
                    i <= current ? null : context.colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A ring that drains smoothly and pulses during the last seconds.
class _CountdownRing extends StatelessWidget {
  const _CountdownRing({required this.seconds, required this.total});
  final int seconds;
  final int total;

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 10;
    final color = urgent ? AppTheme.errorColor : AppTheme.primaryColor;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: seconds <= 5 && seconds > 0 ? 1.08 : 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: SizedBox(
        height: 92,
        width: 92,
        child: Stack(
          fit: StackFit.expand,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: (seconds / total).clamp(0.0, 1.0)),
              duration: const Duration(seconds: 1),
              curve: Curves.linear,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, a) => ScaleTransition(
                    scale: Tween(begin: 1.4, end: 1.0).animate(a),
                    child: FadeTransition(opacity: a, child: child)),
                child: Text(
                  '$seconds',
                  key: ValueKey(seconds),
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: color,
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
