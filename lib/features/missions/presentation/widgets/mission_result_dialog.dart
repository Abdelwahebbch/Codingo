import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

/// Shows whether an answer was right. [onContinue] gets the context of the
/// dialog and must close it.
Future<void> showMissionResult(
  BuildContext context, {
  required bool isCorrect,
  required String message,
  required void Function(BuildContext dialog) onContinue,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: !isCorrect,
    barrierLabel: 'Result',
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, __) => _ResultDialog(
      isCorrect: isCorrect,
      message: message,
      onContinue: () => onContinue(context),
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
                  duration: const Duration(milliseconds: 500),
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
                // An explanation can be longer than a small screen.
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(message,
                        textAlign: TextAlign.center,
                        style: context.theme.textTheme.bodyMedium),
                  ),
                ),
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
    );
  }
}
