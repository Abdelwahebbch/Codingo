import 'package:flutter/material.dart';
import 'package:pfe_test/features/profile/presentation/providers/progress_provider.dart';
import 'package:pfe_test/features/onboarding/presentation/screens/language_selection_screen.dart';
import 'package:provider/provider.dart';
import 'package:pfe_test/core/presentation/animations/fade_slide_in.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';
import 'package:pfe_test/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/injection_container.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _SmartOnboardingScreenState();
}

class _SmartOnboardingScreenState extends State<OnboardingScreen> {
  final List<OnboardingQuestion> questions = sl<GetOnboardingQuestions>()();
  late String _currentQuesId;
  final List<String> _history = [];
  final Map<String, String> _answers = {};
  DateTime? startDate;
  DateTime? endDate;
  int questionsLen = 1;
  bool _isLoading = false;
  bool isLanching = false;

  /// Direction of the last step, for the slide animation.
  bool _forward = true;
  @override
  void initState() {
    super.initState();
    _currentQuesId = questions.first.id;
  }

  void _handleOptionSelect(OnboardingOption option) async {
    switch (option.id) {
      case "hs_student":
        questionsLen = 5;
        break;
      case "uni_student":
        questionsLen = 5;
        break;

      case "explorer":
        questionsLen = 4;
        break;
      default:
    }
    if (option.label.contains("Select range")) {
      final DateTimeRange? selectedRange = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2025),
        lastDate: DateTime(2027),
      );
      if (selectedRange == null) {
        return;
      }

      startDate = selectedRange.start;
      endDate = selectedRange.end;
    }

    if (!mounted) return;
    setState(() {
      _forward = true;
      _history.add(_currentQuesId);
      _answers.addEntries({MapEntry(_currentQuestion.id, option.label)});

      if (option.nextQuestionId != null) {
        _currentQuesId = option.nextQuestionId!;
      }
    });
    if (option.nextQuestionId == null) await _saveUserChoices();
  }

  OnboardingQuestion get _currentQuestion =>
      questions.firstWhere((q) => q.id == _currentQuesId);

  void _goBack() {
    if (_history.isNotEmpty) {
      setState(() {
        _forward = false;
        _currentQuesId = _history.removeLast();
        // Forget the answer to the question we are going back to.
        _answers.remove(_currentQuesId);
      });
    }
  }

  Future<void> _waiting(Map<String, String> answers) async {
    final authService = Provider.of<ProgressProvider>(context, listen: false);
    await authService.updateLanguageSelected("Python");
    await authService.completeOnboarding(answers, null, null);
    await authService.getUserInfo();
  }

  Future<void> _skip() async {
    final Map<String, String> answers = {
      "journey": "Self-Taught Explorer",
      "explorer_objective": "Just exploring for fun",
      "student_objective_": "Learn the basics",
      "commitment": "☕ 15-30 min"
    };
    setState(() {
      isLanching = true;
    });
    try {
      await _waiting(answers);
    } catch (e) {
      debugPrint('Onboarding - skip failed: $e');
      if (!mounted) return;
      setState(() => isLanching = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Something went wrong. Please try again.')));
      return;
    }
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()));
  }

  Future<void> _saveUserChoices() async {
    try {
      setState(() {
        _isLoading = true;
      });

      if (mounted) {
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) => LanguageSelectionScreen(
                    answers: _answers,
                    startDate: startDate,
                    endDate: endDate)));
      }
    } catch (e) {
      debugPrint("Error when saving choices $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_history.length / questionsLen).clamp(0.0, 1.0);
    final textTheme = context.theme.textTheme;
    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _history.isNotEmpty
                            ? IconButton.filledTonal(
                                key: const ValueKey('back'),
                                tooltip: 'Back',
                                onPressed: _goBack,
                                icon: const Icon(Icons.arrow_back_rounded),
                              )
                            : const SizedBox(key: ValueKey('none'), width: 48),
                      ),
                      Expanded(
                        child: Text(
                          'Step ${_history.length + 1} of $questionsLen',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: _history.isEmpty
                            ? TextButton(
                                onPressed: isLanching ? null : _skip,
                                child: isLanching
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Text('Skip'),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: AppTheme.brandGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) {
                      final incoming =
                          child.key == ValueKey(_currentQuestion.id);
                      final dx = (incoming == _forward) ? 0.2 : -0.2;
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position:
                              Tween(begin: Offset(dx, 0), end: Offset.zero)
                                  .animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: ListView(
                      key: ValueKey(_currentQuestion.id),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        Text(_currentQuestion.question,
                            style: textTheme.headlineMedium),
                        const SizedBox(height: 28),
                        for (var i = 0;
                            i < _currentQuestion.options.length;
                            i++)
                          FadeSlideIn.staggered(
                            index: i + 1,
                            child:
                                _buildOptionCard(_currentQuestion.options[i]),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_isLoading) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(OnboardingOption option) {
    final selected = _answers[_currentQuestion.id] == option.label;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      borderColor: selected ? AppTheme.primaryColor : null,
      onTap: () => _handleOptionSelect(option),
      child: Row(
        children: [
          Expanded(
            child: Text(option.label,
                style: context.theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_forward_rounded,
                size: 18, color: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }
}
