import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/missions/presentation/screens/ai_tutor_chat_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/missions/presentation/widgets/choice_challenge.dart';
import 'package:pfe_test/features/missions/presentation/widgets/ordering_challenge.dart';
import 'package:provider/provider.dart';
import 'package:highlight/languages/python.dart';

class MissionDetailScreen extends StatefulWidget {
  final Mission mission;
  final LearningPath? learningPath;
  final Concept? concept;
  final LearningPathMilestone? milestone;
  final bool isLearningPath;

  const MissionDetailScreen({
    super.key,
    required this.isLearningPath,
    required this.mission,
    this.learningPath,
    this.concept,
    this.milestone,
  });

  @override
  State<MissionDetailScreen> createState() => _MissionDetailScreenState();
}

class _MissionDetailScreenState extends State<MissionDetailScreen> {
  late CodeController _codeController;
  // ignore: prefer_typing_uninitialized_variables
  var _currentAnswer;

  @override
  void initState() {
    super.initState();
    _codeController =
        CodeController(text: widget.mission.initialCode, language: python);
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context);

    final isDark = themeManager.themeMode == ThemeMode.dark;
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.mission.title),
          actions: [
            if (widget.mission.type.name == "debug" ||
                widget.mission.type.name == "complete")
              IconButton(
                icon: const Icon(Icons.restore_rounded,
                    color: AppTheme.accentColor),
                onPressed: () {
                  _codeController.text = widget.mission.initialCode!.trim();
                },
              ),
          ],
        ),
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: isDark ? AppTheme.cardColor : const Color(0xFFF5F6FA),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("MISSION OBJECTIVE",
                          style: TextStyle(
                              color: AppTheme.accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                      if (!widget.isLearningPath)
                        TextButton(
                            onPressed: () async {
                              final authService = Provider.of<ProgressProvider>(
                                  context,
                                  listen: false);
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (context) => AlertDialog(
                                  title: Center(
                                      child: Text(
                                    "Warning !",
                                    style: TextStyle(
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black87),
                                  )),
                                  content: const Text(
                                      "Are you sure you want to surrender?"),
                                  actions: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                          },
                                          child: const Text("Cancel"),
                                        ),
                                        TextButton(
                                          onPressed: () async {
                                            final navigator =
                                                Navigator.of(context);
                                            try {
                                              await authService
                                                  .surrenderMission(
                                                      widget.mission.id);
                                            } catch (e) {
                                              debugPrint(
                                                  'Surrender failed: $e');
                                              navigator.pop();
                                              return;
                                            }
                                            navigator
                                              ..pop() // dialog
                                              ..pop(); // mission screen
                                          },
                                          child: const Text("OK"),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: const Text(
                              "Surrendere",
                              style: TextStyle(color: Colors.redAccent),
                            ))
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(widget.mission.description,
                      style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildChallengeInterface(context),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        widget.mission.solution = _codeController.text.trim();
                        _showAITutor(context);
                      },
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text("Ask me"),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _checkAnswer();
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text("Submit"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildChallengeInterface(context) {
    final themeManager = Provider.of<ThemeManager>(context);

    final isDark = themeManager.themeMode == ThemeMode.dark;
    switch (widget.mission.type) {
      case MissionType.debug:
      case MissionType.complete:
        return Container(
          height: 500,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade800),
          ),
          child: SingleChildScrollView(
              child: CodeField(
            minLines: 20,
            controller: _codeController,
            textStyle: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.secondaryColor : Colors.white,
            ),
          )),
        );
      case MissionType.test:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "CODE",
              style: TextStyle(
                color: AppTheme.accentColor, 
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 500,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade800),
              ),
              child: SingleChildScrollView(
                  child: CodeField(
                minLines: 20,
                controller: _codeController,
                textStyle: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.secondaryColor : Colors.white,
                ),
              )),
            ),
            const SizedBox(height: 8),
            const Text(
              "OUTPUT ",
              style: TextStyle(
                color: AppTheme.accentColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            TextField(
              onChanged: (txt) {
                _currentAnswer = txt.trim();
              },
            ),
          ],
        );
      case MissionType.multipleChoice:
      case MissionType.singleChoice:
        if (widget.mission.initialCode == null) {
          return ChoiceChallenge(
              mission: widget.mission,
              onAnswerChanged: (answer) {
                return _currentAnswer = answer;
              });
        } else {
          return Column(
            children: [
              const Text("Test"),
              ChoiceChallenge(
                  mission: widget.mission,
                  onAnswerChanged: (answer) {
                    return _currentAnswer = answer;
                  }),
            ],
          );
        }

      case MissionType.ordering:
        return OrderingChallenge(
            mission: widget.mission,
            onOrderChanged: (order) {
              return _currentAnswer = order;
            });
    }
  }

  void _showAITutor(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: AITutorChat(
              mission: widget.mission, scrollController: controller),
        ),
      ),
    );
  }

  /// The answer to grade for this mission type.
  Object? get _answer {
    switch (widget.mission.type) {
      case MissionType.debug:
      case MissionType.complete:
        return _codeController.text.trim();
      default:
        return _currentAnswer;
    }
  }

  void _showCheckingDialog() {
    showDialog(
      context: context,
      builder: (context) => const AlertDialog(
        content: SizedBox(
          width: 10,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text(
                "Checking...",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkAnswer() async {
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    final mission = widget.mission;

    final needsAiReview = mission.needsAiReview;
    if (needsAiReview) _showCheckingDialog();
    final bool isCorrect = await authService.checkAnswer(mission, _answer);
    if (needsAiReview) {
      if (!mounted) return;
      Navigator.pop(context);
    }
    final double rate = authService.missionRate(mission);

    if (isCorrect && !widget.isLearningPath) {
      authService.updateXp(mission.points);
      final String? solution = switch (mission.type) {
        MissionType.debug || MissionType.complete => _codeController.text.trim(),
        MissionType.test => _currentAnswer.toString(),
        _ => null,
      };
      authService.completeMission(mission.id, rate, solution: solution);
    } else if (!widget.isLearningPath) {
      authService.recordMissionFailure(mission.id);
    } else if (isCorrect) {
      setState(() {
        authService.completeLearningPathMission(mission);
      });
    }
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isCorrect ? "Mission Accomplished !" : "Not Quite..."),
        content: Text(isCorrect
            ? (widget.isLearningPath)
                ? "Great job !"
                : "Great job ! You've earned ${widget.mission.points} XP."
            : "That's not the right answer. Try asking the AI Tutor for a hint!"),
        actions: [
          TextButton(
            onPressed: () async {
              if (isCorrect) {
                if (widget.isLearningPath) {
                  Navigator.pop(context);
                  Navigator.pop(context);
                } else {
                  Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const DashboardScreen()),
                      (Route<dynamic> route) => false);
                }
              } else {
                Navigator.pop(context);
              }
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}
