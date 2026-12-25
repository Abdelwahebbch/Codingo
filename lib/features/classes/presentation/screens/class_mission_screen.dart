import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:highlight/highlight.dart' show Mode;
import 'package:highlight/languages/cpp.dart';
import 'package:highlight/languages/dart.dart';
import 'package:highlight/languages/java.dart';
import 'package:highlight/languages/javascript.dart';
import 'package:highlight/languages/python.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/usecases/classes_usecases.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/utils/class_texts.dart';
import 'package:pfe_test/features/classes/presentation/widgets/class_widgets.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/presentation/screens/ai_tutor_chat_screen.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_challenge.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_result_dialog.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:provider/provider.dart';

/// Editor settings for each language a class can have.
({Mode mode, String fileName}) _editorFor(String language) =>
    switch (language) {
      'JavaScript' => (mode: javascript, fileName: 'main.js'),
      'Dart' => (mode: dart, fileName: 'main.dart'),
      'Java' => (mode: java, fileName: 'Main.java'),
      'C++' => (mode: cpp, fileName: 'main.cpp'),
      _ => (mode: python, fileName: 'main.py'),
    };

/// Plays a mission of a class. The server grades it, and there are no ads.
class ClassMissionScreen extends StatefulWidget {
  const ClassMissionScreen({super.key, required this.mission});

  /// As it was when the screen opened; its progress is then followed live.
  final ClassMission mission;

  @override
  State<ClassMissionScreen> createState() => _ClassMissionScreenState();
}

class _ClassMissionScreenState extends State<ClassMissionScreen> {
  late final ClassesProvider _classes = context.read<ClassesProvider>();
  late final _editor = _editorFor(
      _classes.classById(widget.mission.classId)?.info?.language ?? 'Python');
  late final _codeController =
      CodeController(text: widget.mission.initialCode, language: _editor.mode);

  /// The same object for as long as the screen is open: the widgets of the
  /// challenge keep what the student did.
  late final Mission _challenge = widget.mission.toMission();

  /// Time with the mission on the screen since the last answer.
  final _activeTime = Stopwatch()..start();
  late final AppLifecycleListener _lifecycle;

  Object? _answer;
  List<String> _hints = const [];
  ClassSolution? _solution;
  bool _isGettingHelp = false;

  String get _id => widget.mission.id;
  ClassMission get _mission =>
      _classes.mission(widget.mission.classId, _id) ?? widget.mission;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
        onShow: _activeTime.start, onHide: _activeTime.stop);
    _classes.addListener(_onClassesChanged);
    // An answer may have been graded while this screen was closed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onClassesChanged());
    if (!widget.mission.isFinished) {
      _classes.help.start(_id).catchError((Object e) =>
          debugPrint('ClassMissionScreen - start not recorded: $e'));
    }
  }

  @override
  void dispose() {
    _classes.removeListener(_onClassesChanged);
    _lifecycle.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _onClassesChanged() {
    final outcome = _classes.takeOutcome(_id);
    if (outcome == null || !mounted) return;
    switch (outcome) {
      case AnswerNotSent():
        // The card about the waiting answer explains it.
        break;
      case AnswerRefused(:final failure):
        _say(classErrorText(failure));
      case AnswerGraded(:final result):
        HapticFeedback.mediumImpact();
        showMissionResult(
          context,
          isCorrect: result.isCorrect,
          message: [
            resultText(result, gaveUp: _mission.gaveUpAt != null),
            if (_mission.isCode && !result.isCorrect)
              'An AI checked this code and can be wrong. Your teacher can '
                  'correct it.',
          ].where((text) => text.isNotEmpty).join('\n\n'),
          onContinue: (dialog) {
            Navigator.pop(dialog);
            if (result.isCorrect && mounted) Navigator.pop(context);
          },
        );
    }
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _submit() {
    FocusScope.of(context).unfocus();
    final Object? answer =
        _mission.isCode ? _codeController.text.trimRight() : _answer;
    final isEmpty = switch (answer) {
      final String text => text.trim().isEmpty,
      final List<String> list => list.isEmpty,
      _ => true,
    };
    if (isEmpty) return _say('Give an answer first.');
    final seconds = _activeTime.elapsed.inSeconds;
    _activeTime.reset();
    _classes.submit(_mission, answer!, seconds);
  }

  Future<void> _getHelp(Future<void> Function() action) async {
    if (_isGettingHelp) return;
    setState(() => _isGettingHelp = true);
    try {
      await action();
    } catch (e) {
      debugPrint('ClassMissionScreen - help failed: $e');
      if (mounted) _say(classErrorText(e));
    }
    if (mounted) setState(() => _isGettingHelp = false);
  }

  /// Hints taken earlier come back together, before a new one is counted.
  Future<void> _showHint() => _getHelp(() async {
        final taken = _mission.hintsUsed;
        final number = _hints.length < taken ? taken : _hints.length + 1;
        _hints = await _classes.help.hints(_id, number);
      });

  Future<void> _showSolution() async {
    if (!_mission.isFinished) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.flag_rounded, color: AppTheme.errorColor),
          title: const Text('See the answer?'),
          content: const Text('The mission then gives no XP, and your teacher '
              'sees that you gave up. You can still practise it.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep trying')),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('See the answer'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await _getHelp(() async => _solution = await _classes.help.giveUp(_id));
  }

  void _openTutor() {
    final attempt = switch (_answer) {
      final List<String> list => list.join('\n'),
      final String text => text,
      _ => _mission.isCode ? _codeController.text : '',
    };
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, controller) => Container(
          decoration: BoxDecoration(
            color: context.theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: _ClassTutor(
            mission: _mission,
            attempt: attempt,
            scrollController: controller,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classes = context.watch<ClassesProvider>();
    final view = classes.classById(widget.mission.classId);
    final mission = _mission;
    final unsent = classes.unsentAnswer(_id);
    final isGone = view?.missions != null &&
        classes.mission(widget.mission.classId, _id) == null;
    final isArchived = view?.info?.isArchived ?? false;
    final isClosed = isGone || isArchived || (classes.isLoaded && view == null);
    final canAnswer = !isClosed && !mission.isSolved && unsent == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(MissionTile.styleOf(mission.type).label),
        actions: [
          if (!isClosed)
            IconButton(
              tooltip: 'See the answer',
              icon: Icon(mission.isFinished
                  ? Icons.visibility_outlined
                  : Icons.flag_outlined),
              onPressed: _isGettingHelp ? null : _showSolution,
            ),
        ],
      ),
      bottomNavigationBar: isClosed
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton.icon(
                        onPressed: _openTutor,
                        icon: const Icon(Icons.auto_awesome_rounded,
                            color: AppTheme.accentColor),
                        label: const Text('Ask AI'),
                      ),
                    ),
                    if (!mission.isSolved) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: GradientButton(
                          label: classes.isSending(_id) ? 'CHECKING' : 'SUBMIT',
                          icon: Icons.play_arrow_rounded,
                          isLoading: classes.isSending(_id),
                          height: 52,
                          onPressed: canAnswer ? _submit : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (isGone)
            const ClassNotice(
                icon: Icons.undo_rounded,
                text: 'Your teacher took this mission back.')
          else if (isClosed)
            const ClassNotice(
                icon: Icons.inventory_2_outlined,
                text: 'This class is archived, so its missions are closed.'),
          if (unsent != null) UnsentAnswerCard(answer: unsent),
          if (mission.isSolved)
            const ClassNotice(
                icon: Icons.check_circle,
                color: AppTheme.successColor,
                text: 'You solved this mission.')
          else if (mission.isFinished)
            const ClassNotice(
                icon: Icons.visibility_outlined,
                text: 'You have seen the answer. You can still practise, '
                    'without XP.'),
          MissionHeader(mission: mission.toMission()),
          if (mission.dueAt != null && !mission.isFinished) ...[
            const SizedBox(height: 10),
            Text(
              mission.isLate(DateTime.now())
                  ? 'This was due ${formatMoment(context, mission.dueAt!)}. '
                      'You can still answer; your teacher sees that it is late.'
                  : 'Due ${formatMoment(context, mission.dueAt!)}',
              style: context.theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 16),
          if (_solution != null) _SolutionCard(solution: _solution!),
          IgnorePointer(
            ignoring: !canAnswer,
            child: Opacity(
              opacity: canAnswer ? 1 : 0.5,
              child: MissionChallenge(
                mission: _challenge,
                codeController: _codeController,
                fileName: _editor.fileName,
                onAnswerChanged: (answer) => _answer = answer,
              ),
            ),
          ),
          if (!isClosed && mission.hintCount > 0) ...[
            const SizedBox(height: 16),
            _hintsCard(context, mission),
          ],
        ],
      ),
    );
  }

  Widget _hintsCard(BuildContext context, ClassMission mission) {
    final textTheme = context.theme.textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hints', style: textTheme.titleMedium),
          Text('Your teacher sees how many you use.',
              style: textTheme.bodySmall),
          for (var i = 0; i < _hints.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('${i + 1}. ${_hints[i]}',
                  style: textTheme.bodyMedium
                      ?.copyWith(color: context.colors.onSurface)),
            ),
          if (_hints.length < mission.hintCount)
            TextButton.icon(
              onPressed: _isGettingHelp ? null : _showHint,
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
              label: Text(_hints.length < mission.hintsUsed
                  ? 'Show my hints'
                  : 'Show hint ${_hints.length + 1} of ${mission.hintCount}'),
            ),
        ],
      ),
    );
  }
}

class _SolutionCard extends StatelessWidget {
  const _SolutionCard({required this.solution});

  final ClassSolution solution;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.theme.textTheme;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      borderColor: AppTheme.successColor.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('The answer', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          SelectableText(
            solution.code.isNotEmpty
                ? solution.code
                : solution.lines.length == 1
                    ? solution.lines.single
                    : [
                        for (final (i, line) in solution.lines.indexed)
                          '${i + 1}. $line'
                      ].join('\n'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
          if (solution.explanation.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(solution.explanation, style: textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

/// The tutor for a class mission. It costs no points; the server keeps the
/// conversation, which teachers cannot read.
class _ClassTutor extends StatefulWidget {
  const _ClassTutor(
      {required this.mission,
      required this.attempt,
      required this.scrollController});

  final ClassMission mission;
  final String attempt;
  final ScrollController scrollController;

  @override
  State<_ClassTutor> createState() => _ClassTutorState();
}

class _ClassTutorState extends State<_ClassTutor> {
  late final Future<List<ChatMessage>> _history = context
      .read<ClassesProvider>()
      .conversation(widget.mission)
      .catchError((Object e) {
    debugPrint('ClassMissionScreen - no conversation: $e');
    return const <ChatMessage>[];
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _history,
      builder: (context, history) => !history.hasData
          ? const Center(child: CircularProgressIndicator())
          : TutorChat(
              history: history.data!,
              scrollController: widget.scrollController,
              errorText: classErrorText,
              onAsk: (question) => context
                  .read<ClassesProvider>()
                  .help
                  .askTutor(widget.mission.id, question, widget.attempt),
            ),
    );
  }
}
