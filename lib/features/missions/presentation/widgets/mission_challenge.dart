import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/presentation/widgets/choice_challenge.dart';
import 'package:pfe_test/features/missions/presentation/widgets/mission_tile.dart';
import 'package:pfe_test/features/missions/presentation/widgets/ordering_challenge.dart';

/// Title, reward and objective of a mission.
class MissionHeader extends StatelessWidget {
  const MissionHeader({super.key, required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final style = MissionTile.styleOf(mission.type);
    final textTheme = context.theme.textTheme;
    return AppCard(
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
                    label: mission.nbFailed == 1
                        ? '1 try'
                        : '${mission.nbFailed} tries',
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
        ],
      ),
    );
  }
}

/// Where the answer is given: the editor, the options or the items to order.
class MissionChallenge extends StatelessWidget {
  const MissionChallenge({
    super.key,
    required this.mission,
    required this.codeController,
    required this.onAnswerChanged,
    this.fileName = 'main.py',
  });

  final Mission mission;

  /// Holds the answer of a code mission.
  final CodeController codeController;

  /// Called with the answer of any other mission.
  final ValueChanged<Object> onAnswerChanged;

  /// Shown above the code.
  final String fileName;

  bool get _isCodeMission =>
      mission.type == MissionType.debug || mission.type == MissionType.complete;

  @override
  Widget build(BuildContext context) {
    switch (mission.type) {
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
              onChanged: (txt) => onAnswerChanged(txt.trim()),
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                hintText: 'Expected output',
                prefixIcon: Icon(Icons.terminal_rounded),
              ),
            ),
          ],
        );
      case MissionType.multipleChoice:
      case MissionType.singleChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mission.initialCode != null) ...[
              _codeEditor(readOnly: true),
              const SizedBox(height: 16),
            ],
            if (mission.type == MissionType.multipleChoice)
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text('Select all that apply',
                    style: context.theme.textTheme.bodySmall),
              ),
            ChoiceChallenge(
                mission: mission,
                onAnswerChanged: (answer) => onAnswerChanged(answer as Object)),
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
                mission: mission, onOrderChanged: onAnswerChanged),
          ],
        );
    }
  }

  Widget _codeEditor({bool readOnly = false}) {
    return _EditorFrame(
      fileName: fileName,
      onReset: _isCodeMission && !readOnly
          ? () => codeController.text = mission.initialCode!.trim()
          : null,
      child: CodeTheme(
        data: CodeThemeData(styles: atomOneDarkTheme),
        child: CodeField(
          minLines: readOnly ? 4 : 16,
          readOnly: readOnly,
          controller: codeController,
          textStyle: const TextStyle(fontFamily: 'monospace', fontSize: 14),
          background: const Color(0xFF1B1D2A),
        ),
      ),
    );
  }
}

/// Dark "editor window" chrome around the code field.
class _EditorFrame extends StatelessWidget {
  const _EditorFrame(
      {required this.child, required this.fileName, this.onReset});
  final String fileName;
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
                Text(fileName,
                    style: const TextStyle(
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
