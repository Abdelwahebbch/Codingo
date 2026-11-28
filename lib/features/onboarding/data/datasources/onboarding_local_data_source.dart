import 'package:pfe_test/features/onboarding/domain/entities/onboarding_question.dart';

// The answers are stored as {question id: option label} and sent to the
// learning path generator, so labels are the data:
// - Keep existing ids and labels unchanged: saved answers of existing users
//   and the mission templates (`user_category` = the `journey` label) depend
//   on them.
// - Labels must be unique across all questions: the edit-profile screen finds
//   a saved answer's question by its label. A trailing "_" only keeps a label
//   unique and is hidden in the UI.
// - Every path ends with `commitment`.
const List<OnboardingQuestion> _questions = [
  // ------------------------------------------------------------ who
  OnboardingQuestion(
    id: 'journey',
    question: "Which best describes you right now?",
    options: [
      OnboardingOption(
          id: 'hs_student',
          label: "High School Student",
          nextQuestionId: 'section'),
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
  OnboardingQuestion(
    id: 'section',
    question: "What is your study track?",
    options: [
      OnboardingOption(
          id: 'sc_student',
          label: "Science Section",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'lettre_student',
          label: "Literature Section",
          nextQuestionId: 'student_objective_'),
    ],
  ),
  OnboardingQuestion(
    id: 'student_milestone',
    question: "What milestone are you currently working towards?",
    options: [
      OnboardingOption(
          id: 'undergrad',
          label: "Undergraduate Degree (Bachelor's / Licence)",
          nextQuestionId: 'uni_field'),
      OnboardingOption(
          id: 'graduate',
          label: "Graduate Degree / Engineering Diploma",
          nextQuestionId: 'uni_field'),
    ],
  ),
  OnboardingQuestion(
    id: 'uni_field',
    question: "What are you studying?",
    options: [
      OnboardingOption(
          id: 'field_cs',
          label: "Computer Science / Software Engineering",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'field_engineering',
          label: "Another engineering field",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'field_math',
          label: "Mathematics or natural sciences",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'field_business',
          label: "Business, economics or management",
          nextQuestionId: 'student_objective'),
      OnboardingOption(
          id: 'field_other',
          label: "Something else",
          nextQuestionId: 'student_objective'),
    ],
  ),

  // ------------------------------------------------------------ goal
  OnboardingQuestion(
    id: 'student_objective',
    question: "What is your main objective right now?",
    options: [
      OnboardingOption(
          id: 'exam_prep',
          label: "Exam Prep (Acing upcoming tests)",
          nextQuestionId: 'exam_subject'),
      OnboardingOption(
          id: 'basics',
          label: "Learn the basics",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'getting_ahead',
          label: "Learn outside of class",
          nextQuestionId: 'focus_area'),
      OnboardingOption(
          id: 'interview_prep',
          label: "Prepare for internships & technical interviews",
          nextQuestionId: 'experience_level'),
    ],
  ),
  OnboardingQuestion(
    id: 'exam_subject',
    question: "What will your exam mostly cover?",
    options: [
      OnboardingOption(
          id: 'exam_algorithms',
          label: "Algorithms & pseudocode",
          nextQuestionId: 'exam_range'),
      OnboardingOption(
          id: 'exam_fundamentals',
          label: "Programming fundamentals (variables, loops, functions)",
          nextQuestionId: 'exam_range'),
      OnboardingOption(
          id: 'exam_data_structures',
          label: "Data structures (lists, stacks, trees…)",
          nextQuestionId: 'exam_range'),
      OnboardingOption(
          id: 'exam_oop',
          label: "Object-oriented programming",
          nextQuestionId: 'exam_range'),
      OnboardingOption(
          id: 'exam_databases',
          label: "Databases & SQL",
          nextQuestionId: 'exam_range'),
    ],
  ),
  OnboardingQuestion(
    id: 'exam_range',
    question: "Do you want to select your exam period?",
    options: [
      OnboardingOption(
          id: 'select',
          label: "Select range",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'no', label: "Skip", nextQuestionId: 'experience_level'),
    ],
  ),
  OnboardingQuestion(
    id: 'explorer_objective',
    question: "What is your ultimate goal?",
    options: [
      OnboardingOption(
          id: 'build_apps',
          label: "Build my own apps or websites",
          nextQuestionId: 'project_type'),
      OnboardingOption(
          id: 'start_career',
          label: "Start a career in tech",
          nextQuestionId: 'career_target'),
      OnboardingOption(
          id: 'just_fun',
          label: "Just exploring for fun",
          nextQuestionId: 'student_objective_'),
    ],
  ),
  OnboardingQuestion(
    id: 'project_type',
    question: "What would you like to build first?",
    options: [
      OnboardingOption(
          id: 'project_website',
          label: "A website or web app",
          nextQuestionId: 'student_objective_'),
      OnboardingOption(
          id: 'project_mobile',
          label: "A mobile app",
          nextQuestionId: 'student_objective_'),
      OnboardingOption(
          id: 'project_game',
          label: "A game",
          nextQuestionId: 'student_objective_'),
      OnboardingOption(
          id: 'project_automation',
          label: "A tool that automates boring tasks",
          nextQuestionId: 'student_objective_'),
      OnboardingOption(
          id: 'project_ai',
          label: "A chatbot or AI-powered app",
          nextQuestionId: 'student_objective_'),
    ],
  ),
  OnboardingQuestion(
    id: 'career_target',
    question: "Which role are you aiming for?",
    options: [
      OnboardingOption(
          id: 'role_frontend',
          label: "Front-end developer",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'role_backend',
          label: "Back-end developer",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'role_fullstack',
          label: "Full-stack developer",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'role_mobile',
          label: "Mobile developer",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'role_data',
          label: "Data analyst / data scientist",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'role_unsure',
          label: "Not sure yet, help me choose",
          nextQuestionId: 'experience_level'),
    ],
  ),
  OnboardingQuestion(
    id: 'student_objective_',
    question: "What is your main objective right now?",
    options: [
      OnboardingOption(
          id: 'basics_',
          label: "Learn the basics_",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'master_lang_',
          label: "Master a programming language_",
          nextQuestionId: 'experience_level'),
    ],
  ),
  OnboardingQuestion(
    id: 'focus_area',
    question: "Which area excites you the most?",
    options: [
      OnboardingOption(
          id: 'focus_web',
          label: "Web development",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'focus_mobile',
          label: "Mobile apps",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'focus_data',
          label: "Data science & AI",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'focus_games',
          label: "Game development",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'focus_algorithms',
          label: "Algorithms & problem solving",
          nextQuestionId: 'experience_level'),
      OnboardingOption(
          id: 'focus_unsure',
          label: "Not sure yet, show me around",
          nextQuestionId: 'experience_level'),
    ],
  ),

  // ---------------------------------------------- level, style, time
  OnboardingQuestion(
    id: 'experience_level',
    question: "How much coding have you done so far?",
    options: [
      OnboardingOption(
          id: 'level_none',
          label: "I've never written code",
          nextQuestionId: 'learning_style'),
      OnboardingOption(
          id: 'level_tried',
          label: "I've tried a few tutorials",
          nextQuestionId: 'learning_style'),
      OnboardingOption(
          id: 'level_basics',
          label: "I can write small programs on my own",
          nextQuestionId: 'learning_style'),
      OnboardingOption(
          id: 'level_projects',
          label: "I've built complete projects",
          nextQuestionId: 'learning_style'),
    ],
  ),
  OnboardingQuestion(
    id: 'learning_style',
    question: "How do you learn best?",
    options: [
      OnboardingOption(
          id: 'style_hands_on',
          label: "Writing and fixing real code",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'style_explain',
          label: "Short explanations, then practice",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'style_quiz',
          label: "Quizzes that test my understanding",
          nextQuestionId: 'commitment'),
      OnboardingOption(
          id: 'style_projects',
          label: "Building small projects step by step",
          nextQuestionId: 'commitment'),
    ],
  ),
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
