import 'package:flutter/material.dart';
<<<<<<< HEAD
import 'package:flutter/services.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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

<<<<<<< HEAD
  bool _checking = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool get _isCodeMission =>
      widget.mission.type == MissionType.debug ||
      widget.mission.type == MissionType.complete;

  Future<void> _confirmSurrender() async {
    final authService = context.read<ProgressProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.flag_rounded, color: AppTheme.errorColor),
        title: const Text('Surrender this mission?'),
        content: const Text(
            "You won't earn points for it, and it will be closed for today."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep trying')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Surrender'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await authService.surrenderMission(widget.mission.id);
      navigator.pop();
    } catch (e) {
      debugPrint('Surrender failed: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Could not surrender the mission. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mission = widget.mission;
    final style = MissionTile.styleOf(mission.type);
    final textTheme = context.theme.textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(style.label),
        actions: [
          if (!widget.isLearningPath)
            IconButton(
              tooltip: 'Surrender',
              icon: const Icon(Icons.flag_outlined),
              onPressed: _confirmSurrender,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () {
                    widget.mission.solution = _codeController.text.trim();
                    _showAITutor(context);
                  },
                  icon: const Icon(Icons.auto_awesome_rounded,
                      color: AppTheme.accentColor),
                  label: const Text('Ask AI'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: GradientButton(
                  label: _checking ? 'CHECKING' : 'SUBMIT',
                  icon: Icons.play_arrow_rounded,
                  isLoading: _checking,
                  height: 52,
                  onPressed: _checkAnswer,
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          FadeSlideIn(
            child: AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconBadge(icon: style.icon, color: style.color, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(mission.title, style: textTheme.titleLarge),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                          label: '${mission.points} XP',
                          icon: Icons.bolt,
                          color: AppTheme.accentColor),
                      Pill(
                          label: 'Difficulty ${mission.difficulty}',
                          icon: Icons.local_fire_department,
                          color: AppTheme.warningColor),
                      if (mission.nbFailed > 0)
                        Pill(
                            label: '${mission.nbFailed} tries',
                            icon: Icons.replay_rounded,
                            color: AppTheme.errorColor),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('OBJECTIVE',
                      style: textTheme.labelSmall?.copyWith(
                          color: AppTheme.accentColor,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(mission.description,
                      style: textTheme.bodyLarge?.copyWith(height: 1.45)),
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
                ],
              ),
            ),
          ),
<<<<<<< HEAD
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: _buildChallengeInterface(context),
          ),
        ],
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
      ),
    );
  }

<<<<<<< HEAD
  Widget _codeEditor({bool readOnly = false}) {
    return _EditorFrame(
      onReset: _isCodeMission && !readOnly
          ? () => _codeController.text = widget.mission.initialCode!.trim()
          : null,
      child: CodeTheme(
        data: CodeThemeData(styles: atomOneDarkTheme),
        child: CodeField(
          minLines: readOnly ? 4 : 16,
          readOnly: readOnly,
          controller: _codeController,
          textStyle: const TextStyle(fontFamily: 'monospace', fontSize: 14),
          background: const Color(0xFF1B1D2A),
        ),
      ),
    );
  }

  Widget _buildChallengeInterface(BuildContext context) {
    switch (widget.mission.type) {
      case MissionType.debug:
      case MissionType.complete:
        return _codeEditor();
      case MissionType.test:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _codeEditor(),
            const SizedBox(height: 16),
            TextField(
              onChanged: (txt) => _currentAnswer = txt.trim(),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                hintText: 'Expected output',
                prefixIcon: Icon(Icons.terminal_rounded),
              ),
            ),
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
          ],
        );
      case MissionType.multipleChoice:
      case MissionType.singleChoice:
<<<<<<< HEAD
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.mission.initialCode != null) ...[
              _codeEditor(readOnly: true),
              const SizedBox(height: 16),
            ],
            if (widget.mission.type == MissionType.multipleChoice)
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text('Select all that apply',
                    style: context.theme.textTheme.bodySmall),
              ),
            ChoiceChallenge(
                mission: widget.mission,
                onAnswerChanged: (answer) => _currentAnswer = answer),
          ],
        );
      case MissionType.ordering:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10, left: 4),
              child: Text('Drag the items into the right order',
                  style: context.theme.textTheme.bodySmall),
            ),
            OrderingChallenge(
                mission: widget.mission,
                onOrderChanged: (order) => _currentAnswer = order),
          ],
        );
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    }
  }

  void _showAITutor(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
<<<<<<< HEAD
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: context.theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
=======
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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

<<<<<<< HEAD
  Future<void> _checkAnswer() async {
    final authService = context.read<ProgressProvider>();
    final mission = widget.mission;

    setState(() => _checking = true);
    final bool isCorrect;
    try {
      isCorrect = await authService.checkAnswer(mission, _answer);
    } catch (e) {
      debugPrint('MissionDetail - check failed: $e');
      if (!mounted) return;
      setState(() => _checking = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not check your answer. Try again.')));
      return;
    }
    if (!mounted) return;
    setState(() => _checking = false);
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    final double rate = authService.missionRate(mission);

    if (isCorrect && !widget.isLearningPath) {
      authService.updateXp(mission.points);
      final String? solution = switch (mission.type) {
<<<<<<< HEAD
        MissionType.debug ||
        MissionType.complete =>
          _codeController.text.trim(),
=======
        MissionType.debug || MissionType.complete => _codeController.text.trim(),
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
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
<<<<<<< HEAD
    HapticFeedback.mediumImpact();
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: !isCorrect,
      barrierLabel: 'Result',
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (context, _, __) => _ResultDialog(
        isCorrect: isCorrect,
        message: isCorrect
            ? (widget.isLearningPath
                ? 'Great job!'
                : "Great job! You've earned ${widget.mission.points} XP.")
            : "That's not the right answer. Try asking the AI Tutor for a hint!",
        onContinue: () {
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
      ),
      transitionBuilder: (context, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: child,
        ),
      ),
    );
  }
}

/// Dark "editor window" chrome around the code field.
class _EditorFrame extends StatelessWidget {
  const _EditorFrame({required this.child, this.onReset});
  final Widget child;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1B1D2A),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            color: const Color(0xFF14161F),
            child: Row(
              children: [
                for (final c in const [
                  Color(0xFFFF5F57),
                  Color(0xFFFEBC2E),
                  Color(0xFF28C840)
                ]) ...[
                  CircleAvatar(radius: 5, backgroundColor: c),
                  const SizedBox(width: 6),
                ],
                const SizedBox(width: 8),
                const Text('main.py',
                    style: TextStyle(
                        color: Colors.white54,
                        fontFamily: 'monospace',
                        fontSize: 12)),
                const Spacer(),
                if (onReset != null)
                  TextButton.icon(
                    onPressed: onReset,
                    style: TextButton.styleFrom(
                        foregroundColor: AppTheme.accentColor,
                        visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text('Reset', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _ResultDialog extends StatelessWidget {
  const _ResultDialog({
    required this.isCorrect,
    required this.message,
    required this.onContinue,
  });

  final bool isCorrect;
  final String message;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final color = isCorrect ? AppTheme.successColor : AppTheme.errorColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (context, t, child) =>
                      Transform.scale(scale: t, child: child),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      isCorrect
                          ? Icons.emoji_events_rounded
                          : Icons.sentiment_dissatisfied_rounded,
                      size: 52,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(isCorrect ? 'Mission accomplished!' : 'Not quite…',
                    textAlign: TextAlign.center,
                    style: context.theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(message,
                    textAlign: TextAlign.center,
                    style: context.theme.textTheme.bodyMedium),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: isCorrect
                      ? GradientButton(label: 'CONTINUE', onPressed: onContinue)
                      : OutlinedButton(
                          onPressed: onContinue,
                          child: const Text('TRY AGAIN')),
                ),
              ],
            ),
          ),
        ),
      ),
=======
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
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    );
  }
}
