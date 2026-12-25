import 'package:flutter/material.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/presentation/widgets/bits.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/presentation/providers/classes_provider.dart';
import 'package:pfe_test/features/classes/presentation/utils/class_texts.dart';
import 'package:provider/provider.dart';

/// A short message with an icon, such as "This class is archived".
class ClassNotice extends StatelessWidget {
  const ClassNotice(
      {super.key,
      required this.icon,
      required this.text,
      this.color = AppTheme.primaryColor});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      borderColor: color.withValues(alpha: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: context.theme.textTheme.bodyMedium
                      ?.copyWith(color: context.colors.onSurface))),
        ],
      ),
    );
  }
}

/// How many missions are finished, as squares and as a number.
class ClassProgress extends StatelessWidget {
  const ClassProgress({super.key, required this.finished, required this.total});

  final int finished;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(child: Bits(value: total == 0 ? 0 : finished / total)),
        const SizedBox(width: 10),
        Text(total == 0 ? 'No missions yet' : '$finished of $total',
            style: context.theme.textTheme.bodySmall),
      ],
    );
  }
}

/// An answer the server does not have yet, with why and what can be done.
class UnsentAnswerCard extends StatelessWidget {
  const UnsentAnswerCard({super.key, required this.answer});

  final PendingAnswer answer;

  Future<void> _discard(BuildContext context) async {
    final classes = context.read<ClassesProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this answer?'),
        content: const Text('It will not be sent. If the connection broke at '
            'the last moment, it may have been counted already.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep it')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard')),
        ],
      ),
    );
    if (confirmed == true) await classes.discard(answer.missionId);
  }

  @override
  Widget build(BuildContext context) {
    final classes = context.watch<ClassesProvider>();
    final isSending = classes.isSending(answer.missionId);
    final failure = classes.unsentBecause(answer.missionId);
    final textTheme = context.theme.textTheme;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      borderColor: AppTheme.errorColor.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                  isSending
                      ? Icons.cloud_upload_outlined
                      : Icons.cloud_off_rounded,
                  color: isSending
                      ? context.colors.onSurfaceVariant
                      : AppTheme.errorColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    isSending ? 'Sending your answer…' : 'Answer not sent yet',
                    style: textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(answer.missionTitle, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Text(answer.text,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
          ),
          if (!isSending) ...[
            const SizedBox(height: 8),
            Text(
                'It is saved on this phone. ${switch (failure) {
                  NetworkFailure() ||
                  null =>
                    'It is sent when the connection is back.',
                  _ => classErrorText(failure),
                }}',
                style: textTheme.bodySmall),
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: () => classes.resend(answer.missionId),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Send again'),
                ),
                TextButton(
                  onPressed: () => _discard(context),
                  child: const Text('Discard'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
