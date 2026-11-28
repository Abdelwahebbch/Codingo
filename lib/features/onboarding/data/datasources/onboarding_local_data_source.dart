import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';

<<<<<<< HEAD
=======
import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
const List<OnboardingQuestion> _questions = [
  OnboardingQuestion(
    id: 'journey',
    question: "Which best describes you right now?",
    options: [
      OnboardingOption(
          id: 'hs_student',
          label: "High School Student",
          nextQuestionId:
              'section'), // Skips milestone since high school is assumed
      OnboardingOption(
          id: 'uni_student',
          label: "University / College Student",
          nextQuestionId: 'student_milestone'),
      OnboardingOption(
          id: 'explorer',
          label: "Self-Taught Explorer",
          nextQuestionId: 'explorer_objective'),
    ],
  ),
<<<<<<< HEAD
=======

  
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'section',
    question: "What is your study track?",
    options: [
      OnboardingOption(
          id: 'sc_student',
          label: "Science Section",
          nextQuestionId:
              'student_objective'), // Skips milestone since high school is assumed
      OnboardingOption(
          id: 'lettre_student',
          label: "Literature Section",
          nextQuestionId: 'student_objective_'),
    ],
  ),
<<<<<<< HEAD
=======

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'student_milestone',
    question: "What milestone are you currently working towards?",
    options: [
      OnboardingOption(
          id: 'undergrad',
          label: "Undergraduate Degree (Bachelor's / Licence)",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'graduate',
          label: "Graduate Degree / Engineering Diploma",
          nextQuestionId: 'student_objective'),
    ],
  ),
<<<<<<< HEAD
  OnboardingQuestion(
=======

OnboardingQuestion(
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    id: 'student_objective_',
    question: "What is your main objective right now?",
    options: [
      OnboardingOption(
          id: 'basics_',
          label: "Learn the basics_",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'master_lang_',
          label: "Master a programming language_",
          nextQuestionId: 'commitment'),
    ],
  ),
<<<<<<< HEAD
=======

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'student_objective',
    question: "What is your main objective right now?",
    options: [
      OnboardingOption(
          id: 'exam_prep',
          label: "Exam Prep (Acing upcoming tests)",
          nextQuestionId: 'exam_range'),
      OnboardingOption(
          id: 'basics',
          label: "Learn the basics",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'getting_ahead',
          label: "Learn outside of class",
          nextQuestionId: 'commitment'),
    ],
  ),
<<<<<<< HEAD
=======

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'exam_range',
    question: "Do you want to select your exam period?",
    options: [
      OnboardingOption(
          id: 'select',
          label: "Select range",
          nextQuestionId:
              'commitment'), // Skips milestone since high school is assumed
      OnboardingOption(id: 'no', label: "Skip", nextQuestionId: 'commitment'),
    ],
  ),
<<<<<<< HEAD
=======

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'explorer_objective',
    question: "What is your ultimate goal?",
    options: [
      OnboardingOption(
          id: 'build_apps',
          label: "Build my own apps or websites",
          nextQuestionId: 'student_objective_'),
      OnboardingOption(
          id: 'start_career',
          label: "Start a career in tech",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'just_fun',
          label: "Just exploring for fun",
          nextQuestionId: 'student_objective_'),
    ],
  ),
<<<<<<< HEAD
=======

>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  OnboardingQuestion(
    id: 'commitment',
    question: "How much time can you dedicate daily?",
    options: [
      OnboardingOption(id: 'casual', label: "☕ 15-30 min"),
      OnboardingOption(id: 'consistent', label: "⚡ 1-2 hours"),
      OnboardingOption(id: 'intensive', label: "🔥 3+ hours"),
    ],
  ),
];

/// Bundled onboarding questionnaire.
class OnboardingLocalDataSource {
  const OnboardingLocalDataSource();

  List<OnboardingQuestion> getQuestions() => _questions;
}
