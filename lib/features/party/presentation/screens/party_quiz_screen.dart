import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';
import 'package:pfe_test/features/party/presentation/providers/party_provider.dart';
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
  static const _roundSeconds = 30;
  static const _revealDelay = Duration(seconds: 2);

  late final PartyProvider _provider;
  late final Party _party;
  int _currentRound = 1;
  int _timeRemaining = _roundSeconds;
  int? _selectedIndex;
  bool _answered = false;
  bool _revealed = false;
  Timer? _timer;

  PartyQuizQuestion get _currentQuestion =>
      widget.questions[(_currentRound - 1) % widget.questions.length];

  @override
  void initState() {
    super.initState();
    _provider = Provider.of<PartyProvider>(context, listen: false);
    _party = _provider.party;
    _provider.beginGame().catchError(
        (Object e) => debugPrint('PartyQuiz - reset failed: $e'));
    _startRound();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRound() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _timeRemaining--);
      if (_timeRemaining <= 0) _endRound();
    });
  }

  /// Players answer at their own pace, but rounds end together when the
  /// timer runs out, so everyone stays on the same question.
  void _selectAnswer(int index) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _selectedIndex = index;
    });
  }

  void _endRound() {
    _timer?.cancel();
    setState(() {
      _answered = true;
      _revealed = true;
    });
    _provider.recordAnswer(
        isCorrect: _selectedIndex == _currentQuestion.correct);

    Future.delayed(_revealDelay, () async {
      if (!mounted) return;
      if (_currentRound < _party.totalRounds) {
        setState(() {
          _currentRound++;
          _timeRemaining = _roundSeconds;
          _answered = false;
          _revealed = false;
          _selectedIndex = null;
        });
        _startRound();
      } else {
        await _finish();
      }
    });
  }

  Future<void> _finish() async {
    try {
      await _provider.submitAnswer();
    } catch (e) {
      debugPrint('PartyQuiz - submit failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not send your score. Results may be '
                'incomplete.')));
      }
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => PartyResultsScreen(rowId: _party.partyId),
      ),
    );
  }

  Future<void> _leave() async {
    _timer?.cancel();
    try {
      await _provider.leaveLobby(null);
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
    final currentQuestion = _currentQuestion;
    return SafeArea(
      child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('To leave the quiz, tap the back arrow in the top-left corner.'),
            ),
          );
        },
          child: Scaffold(
            body: Column(
              children: [
                Stack(
                  children: [
                    Container(
                        height: 70,
                        width: double.infinity,
                        color: AppTheme.primaryColor),
                    Positioned(
                        bottom: 2,
                        left: 0,
                        right: 0,
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 3,
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                                size: 25,
                              ),
                              onPressed: _leave,
                            ),
      
                            const SizedBox(width: 20),
      
                            Text(
              '${_party.partyName} - Round $_currentRound/${_party.totalRounds}',style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),),
      
                      
                          ],
                        ))
                  ],
                ),
                Container(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Time Remaining',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$_timeRemaining s',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: _timeRemaining <= 10
                                      ? Colors.red
                                      : AppTheme.primaryColor,
                                ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Players Online',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${_party.memberCount}/${_party.maxMembers}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
      
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.accentColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            currentQuestion.category,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          currentQuestion.question,
                          style:
                              Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 30),
      
                        Expanded(
                          child: ListView.builder(
                            itemCount: currentQuestion.options.length,
                            itemBuilder: (context, index) {
                              final option =
                                  currentQuestion.options[index].toString();
                              final isSelected = _selectedIndex == index;
                              final isCorrect =
                                  index == currentQuestion.correct;
                              final showResult = _revealed;
      
                              Color backgroundColor;
                              if (!showResult) {
                                backgroundColor = isSelected
                                    ? AppTheme.primaryColor.withValues(alpha: 0.2)
                                    : AppTheme.cardColor;
                              } else {
                                if (isCorrect) {
                                  backgroundColor =
                                      Colors.green.withValues(alpha: 0.2);
                                } else if (isSelected && !isCorrect) {
                                  backgroundColor =
                                      Colors.red.withValues(alpha: 0.2);
                                } else {
                                  backgroundColor = AppTheme.cardColor;
                                }
                              }
      
                              return GestureDetector(
                                onTap: _answered
                                    ? null
                                    : () => _selectAnswer(index),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: backgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primaryColor
                                          : Colors.grey.withValues(alpha: 0.2),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor
                                              .withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Center(
                                          child: Text(
                                            String.fromCharCode(65 + index),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Text(
                                          option,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                      if (showResult)
                                        Icon(
                                          isCorrect ? Icons.check : Icons.close,
                                          color: isCorrect
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
      
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _currentRound / _party.totalRounds,
                          minHeight: 8,
                          backgroundColor: Colors.grey[300],
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.primaryColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
    );
  }
}
