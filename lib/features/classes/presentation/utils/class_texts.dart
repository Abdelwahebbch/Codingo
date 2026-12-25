import 'package:flutter/material.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';

/// Explains an error of a class function to the student.
String classErrorText(Object error) => switch (error) {
      NetworkFailure() => 'No connection. Check your internet and try again.',
      RefusedFailure(:final reason) => switch (reason) {
          'alreadySolved' => 'You already solved this mission.',
          'missionWithdrawn' => 'Your teacher took this mission back.',
          'classArchived' =>
            'This class is archived, so its missions are closed.',
          'centreNotApproved' => 'This training centre is not active now.',
          'notAllowed' => 'You are not in this class any more.',
          'tooManyAttempts' =>
            'You have reached the maximum number of tries for this mission.',
          'emptyAnswer' => 'Your answer is empty.',
          'aiLimit' =>
            'The AI has reached its limit for your class today. Try again '
                'tomorrow.',
          'aiFailed' => 'The AI could not answer. Try again.',
          _ => 'This did not work. Try again.',
        },
      _ => 'Something went wrong. Try again.',
    };

/// Why a code does not lead into a class.
String classCodeText(ClassCodeStatus status) => switch (status) {
      ClassCodeStatus.notFound =>
        'No class has this code. Check it with your teacher.',
      ClassCodeStatus.closed => 'This class does not accept students now.',
      ClassCodeStatus.removed =>
        'You were removed from this class. Ask your teacher for a new code.',
      ClassCodeStatus.ownClass => 'You teach this class.',
      ClassCodeStatus.tooMany => 'Too many wrong codes. Try again in an hour.',
      ClassCodeStatus.open || ClassCodeStatus.joined => '',
    };

String resultText(AnswerResult result, {required bool gaveUp}) {
  if (!result.isCorrect) {
    return result.reason.isNotEmpty
        ? result.reason
        : "That's not the right answer. A hint or the AI tutor can help.";
  }
  final xp = result.xp > 0
      ? "You've earned ${result.xp} XP."
      : gaveUp
          ? 'No XP, because you had seen the answer.'
          : '';
  return [
    if (xp.isNotEmpty) xp,
    if (result.isXpCapped)
      'You reached the most XP that classes give in one day.',
    if (result.explanation.isNotEmpty) result.explanation,
  ].join('\n\n');
}

String formatDay(BuildContext context, DateTime day) =>
    MaterialLocalizations.of(context).formatMediumDate(day);

String formatMoment(BuildContext context, DateTime time) =>
    '${formatDay(context, time)}, '
    '${TimeOfDay.fromDateTime(time).format(context)}';
