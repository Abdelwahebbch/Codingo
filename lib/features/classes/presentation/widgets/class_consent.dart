import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/core/theme/app_theme.dart';

/// What the teacher will see, in French and in English. The text comes from
/// `docs/class_consent.md`: change both together.
class ClassConsent extends StatefulWidget {
  const ClassConsent({super.key, required this.wasMember});

  final bool wasMember;

  @override
  State<ClassConsent> createState() => _ClassConsentState();
}

typedef _Consent = ({
  String title,
  List<String> sees,
  String again,
  List<String> rest
});

const _french = (
  title: 'Ce que votre enseignant verra',
  sees: [
    'Le nom que vous donnez et la date de votre inscription.',
    'Votre travail sur les missions de cette classe : réponses, code, nombre '
        'd’essais, temps passé, indices demandés, et si vous avez utilisé le '
        'tuteur.',
    'Les notions que vous maîtrisez et celles qui vous posent problème.',
  ],
  again: 'Votre travail d’avant dans cette classe sera de nouveau visible.',
  rest: [
    'Les responsables du centre peuvent le voir aussi. Personne n’y verra '
        'votre adresse e-mail, vos missions personnelles ni vos conversations '
        'avec le tuteur. Les autres élèves ne voient pas vos difficultés.',
    'Vous pouvez quitter la classe à tout moment. Votre nom et votre travail '
        'ne seront alors plus visibles ; vos résultats restent dans les totaux '
        'de la classe, sans votre nom.',
  ],
);

const _english = (
  title: 'What your teacher will see',
  sees: [
    'The name you give and the date you joined.',
    'Your work on the missions of this class: answers, code, number of tries, '
        'time spent, hints you asked for, and whether you used the tutor.',
    'The concepts you know well and those you find difficult.',
  ],
  again: 'Your earlier work in this class will be visible again.',
  rest: [
    'The admins of the centre can see it too. Nobody there sees your email '
        'address, your personal missions or your conversations with the tutor. '
        'Other students do not see your difficulties.',
    'You can leave the class at any time. Your name and work are then hidden; '
        'your results stay in the class totals, without your name.',
  ],
);

class _ClassConsentState extends State<ClassConsent> {
  /// French first, unless the phone is in English.
  late bool _isFrench =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode != 'en';

  @override
  Widget build(BuildContext context) {
    final _Consent text = _isFrench ? _french : _english;
    final style = context.theme.textTheme.bodyMedium;
    Widget point(String line, [TextStyle? own]) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: style),
              Expanded(child: Text(line, style: own ?? style)),
            ],
          ),
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('Français')),
              ButtonSegment(value: false, label: Text('English')),
            ],
            selected: {_isFrench},
            onSelectionChanged: (value) =>
                setState(() => _isFrench = value.single),
          ),
          const SizedBox(height: 14),
          Text(text.title, style: context.theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final line in text.sees) point(line),
          if (widget.wasMember)
            point(
                text.again,
                style?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: context.colors.onSurface)),
          for (final line in text.rest)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(line, style: style),
            ),
        ],
      ),
    );
  }
}
