import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pfe_test/core/ads/ad_service.dart';
import 'package:pfe_test/injection_container.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:pfe_test/features/learning_path/domain/entities/concept.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/entities/milestone.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/missions/presentation/screens/ai_tutor_chat_screen.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_challenge.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_result_dialog.dart';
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

  bool _checking = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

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
            child: MissionHeader(mission: mission),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 50),
            child: MissionChallenge(
              mission: mission,
              codeController: _codeController,
              onAnswerChanged: (answer) => _currentAnswer = answer,
            ),
          ),
        ],
      ),
    );
  }

  void _showAITutor(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
    final double rate = authService.missionRate(mission);

    if (isCorrect && !widget.isLearningPath) {
      authService.updateXp(mission.points);
      final String? solution = switch (mission.type) {
        MissionType.debug ||
        MissionType.complete =>
          _codeController.text.trim(),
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
    HapticFeedback.mediumImpact();
    await showMissionResult(
      context,
      isCorrect: isCorrect,
      message: isCorrect
          ? (widget.isLearningPath
              ? 'Great job!'
              : "Great job! You've earned ${widget.mission.points} XP.")
          : "That's not the right answer. Try asking the AI Tutor for a hint!",
      onContinue: (dialog) {
        if (isCorrect) {
          // Leave the result dialog first, so the screen behind the
          // interstitial is the mission screen and not a stale dialog.
          Navigator.pop(dialog);
          sl<AdService>().onMissionCompleted(onDone: () {
            if (!mounted) return;
            if (widget.isLearningPath) {
              Navigator.pop(context);
            } else {
              Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const DashboardScreen()),
                  (Route<dynamic> route) => false);
            }
          });
        } else {
          Navigator.pop(dialog);
        }
      },
    );
  }
}
