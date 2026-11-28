import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';
import 'package:pfe_test/features/onboarding/domain/services/onboarding_flow.dart';

void main() {
  final questions = const OnboardingLocalDataSource().getQuestions();
  final byId = {for (final q in questions) q.id: q};

  group('questionnaire integrity', () {
    test('question ids are unique and every next question exists', () {
      expect(byId.length, questions.length);
      for (final q in questions) {
        for (final o in q.options) {
          if (o.nextQuestionId != null) {
            expect(byId, contains(o.nextQuestionId),
                reason: '${q.id}/${o.id} points to a missing question');
          }
        }
      }
    });

    test('labels are unique across questions (edit profile looks them up)', () {
      final labels = [
        for (final q in questions) ...q.options.map((o) => o.label)
      ];
      expect(labels.toSet().length, labels.length);
    });

    test('every path ends with commitment, without cycles', () {
      void walk(String id, List<String> path) {
        expect(path, isNot(contains(id)), reason: 'cycle: $path → $id');
        final q = byId[id]!;
        for (final o in q.options) {
          if (o.nextQuestionId == null) {
            expect(id, 'commitment', reason: 'path ends early: $path → $id');
          } else {
            walk(o.nextQuestionId!, [...path, id]);
          }
        }
      }

      walk(questions.first.id, []);
    });

    test('every question is reachable', () {
      final seen = <String>{};
      void visit(String id) {
        if (!seen.add(id)) return;
        for (final o in byId[id]!.options) {
          if (o.nextQuestionId != null) visit(o.nextQuestionId!);
        }
      }

      visit(questions.first.id);
      expect(seen, byId.keys.toSet());
    });

    test('journey labels match the mission template categories', () {
      expect(byId['journey']!.options.map((o) => o.label), [
        'High School Student',
        'University / College Student',
        'Self-Taught Explorer',
      ]);
    });

    test("existing users' saved answers still exist", () {
      const legacy = {
        'section': ['Science Section', 'Literature Section'],
        'student_milestone': [
          "Undergraduate Degree (Bachelor's / Licence)",
          'Graduate Degree / Engineering Diploma',
        ],
        'student_objective': [
          'Exam Prep (Acing upcoming tests)',
          'Learn the basics',
          'Learn outside of class',
        ],
        'student_objective_': [
          'Learn the basics_',
          'Master a programming language_',
        ],
        'exam_range': ['Select range', 'Skip'],
        'explorer_objective': [
          'Build my own apps or websites',
          'Start a career in tech',
          'Just exploring for fun',
        ],
        'commitment': ['☕ 15-30 min', '⚡ 1-2 hours', '🔥 3+ hours'],
      };
      legacy.forEach((id, labels) {
        expect(byId[id]!.options.map((o) => o.label), containsAll(labels),
            reason: id);
      });
    });

    test('the exam period option opens the date picker (id "select")', () {
      expect(byId['exam_range']!.options.map((o) => o.id), contains('select'));
    });

    test('uniqueness underscores are hidden from users', () {
      expect(displayAnswer('Learn the basics_'), 'Learn the basics');
      final o = byId['student_objective_']!.options.first;
      expect(o.text, 'Learn the basics');
      expect(o.label, 'Learn the basics_');
    });
  });

  group('remainingSteps', () {
    test('counts the longest branch', () {
      // journey → milestone → field → objective → exam subject → exam
      // period → experience → style → commitment
      expect(remainingSteps(questions, 'journey'), 9);
      expect(remainingSteps(questions, 'section'), 7);
      expect(remainingSteps(questions, 'commitment'), 1);
    });

    test('the counter never runs past its total on any path', () {
      void walk(String id, int answered) {
        final total = answered + remainingSteps(questions, id);
        expect(answered + 1, lessThanOrEqualTo(total));
        for (final o in byId[id]!.options) {
          if (o.nextQuestionId != null) walk(o.nextQuestionId!, answered + 1);
        }
      }

      walk('journey', 0);
    });

    test('survives cycles and unknown ids', () {
      const looping = [
        OnboardingQuestion(id: 'a', question: '', options: [
          OnboardingOption(id: '1', label: 'x', nextQuestionId: 'b'),
        ]),
        OnboardingQuestion(id: 'b', question: '', options: [
          OnboardingOption(id: '2', label: 'y', nextQuestionId: 'a'),
        ]),
      ];
      expect(remainingSteps(looping, 'a'), 2);
      expect(remainingSteps(looping, 'nope'), 0);
    });
  });

  group('recommendLanguage', () {
    String? lang(Map<String, String> answers) =>
        recommendLanguage(answers)?.language;

    test('a named project decides', () {
      expect(lang({'project_type': 'A mobile app'}), 'Dart');
      expect(lang({'project_type': 'A game'}), 'C++');
      expect(lang({'project_type': 'A website or web app'}), 'JavaScript');
      expect(lang({'project_type': 'A chatbot or AI-powered app'}), 'Python');
    });

    test('then the target role, then the area of interest', () {
      expect(lang({'career_target': 'Back-end developer'}), 'Java');
      expect(lang({'focus_area': 'Data science & AI'}), 'Python');
      expect(
          lang({
            'project_type': 'A mobile app',
            'student_objective_': 'Learn the basics_',
          }),
          'Dart');
    });

    test('beginners and exam students start with Python', () {
      expect(lang({'student_objective': 'Learn the basics'}), 'Python');
      expect(lang({'student_objective_': 'Learn the basics_'}), 'Python');
      expect(lang({'student_objective': 'Exam Prep (Acing upcoming tests)'}),
          'Python');
      expect(lang({'exam_subject': 'Object-oriented programming'}), 'Java');
    });

    test('no suggestion when nothing points to a language', () {
      expect(recommendLanguage({'journey': 'Self-Taught Explorer'}), isNull);
      expect(lang({'focus_area': 'Not sure yet, show me around'}), isNull);
    });

    test('every suggested language is one the app offers', () {
      const offered = {'Python', 'JavaScript', 'Dart', 'Java', 'C++'};
      for (final q in questions) {
        for (final o in q.options) {
          final r = recommendLanguage({q.id: o.label});
          if (r != null) expect(offered, contains(r.language), reason: o.label);
        }
      }
    });
  });
}
