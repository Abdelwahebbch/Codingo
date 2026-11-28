import 'package:pfe_test/features/learning_path/domain/entities/learning_resource.dart';

/// Bundled sample learning resources (no backend table yet).
class LearningResourcesLocalDataSource {
  const LearningResourcesLocalDataSource();

  List<LearningResource> getSampleVideoResources() {
    return [
      LearningResource(
        id: 'vid_001',
        title: 'Python Variables Explained',
<<<<<<< HEAD
        description:
            'Complete guide to understanding variables and data types in Python',
        type: ResourceType.video,
        url: 'https://youtube.com/watch?v=example1',
        thumbnailUrl:
            'https://via.placeholder.com/320x180?text=Python+Variables',
=======
        description: 'Complete guide to understanding variables and data types in Python',
        type: ResourceType.video,
        url: 'https://youtube.com/watch?v=example1',
        thumbnailUrl: 'https://via.placeholder.com/320x180?text=Python+Variables',
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        duration: const Duration(minutes: 15),
        difficulty: DifficultyLevel.beginner,
        rating: 4.8,
        reviewCount: 1250,
        tags: ['variables', 'basics', 'python', 'data-types'],
        author: 'Code Academy',
        publishedDate: DateTime(2024, 1, 15),
        language: 'en',
        source: 'YouTube',
      ),
      LearningResource(
        id: 'vid_002',
        title: 'Advanced OOP Concepts',
<<<<<<< HEAD
        description:
            'Deep dive into object-oriented programming principles and design patterns',
=======
        description: 'Deep dive into object-oriented programming principles and design patterns',
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        type: ResourceType.video,
        url: 'https://youtube.com/watch?v=example2',
        thumbnailUrl: 'https://via.placeholder.com/320x180?text=OOP+Advanced',
        duration: const Duration(minutes: 45),
        difficulty: DifficultyLevel.advanced,
        rating: 4.6,
        reviewCount: 890,
        tags: ['oop', 'design-patterns', 'advanced'],
        author: 'Tech Master',
        publishedDate: DateTime(2024, 2, 20),
        language: 'en',
        source: 'YouTube',
      ),
    ];
  }

  List<LearningResource> getSampleDocumentation() {
    return [
      LearningResource(
        id: 'doc_001',
        title: 'Python Official Documentation',
<<<<<<< HEAD
        description:
            'Official Python documentation with comprehensive guides and API reference',
=======
        description: 'Official Python documentation with comprehensive guides and API reference',
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        type: ResourceType.documentation,
        url: 'https://docs.python.org',
        difficulty: DifficultyLevel.intermediate,
        rating: 4.9,
        reviewCount: 5000,
        tags: ['official', 'reference', 'comprehensive'],
        author: 'Python Software Foundation',
        publishedDate: DateTime(2023, 1, 1),
        language: 'en',
        source: 'Official',
      ),
      LearningResource(
        id: 'doc_002',
        title: 'Django REST Framework Guide',
        description: 'Complete guide to building REST APIs with Django',
        type: ResourceType.documentation,
        url: 'https://www.django-rest-framework.org',
        difficulty: DifficultyLevel.intermediate,
        rating: 4.7,
        reviewCount: 2100,
        tags: ['django', 'rest-api', 'web-development'],
        author: 'Django Community',
        publishedDate: DateTime(2024, 3, 10),
        language: 'en',
        source: 'Official',
      ),
    ];
  }

  List<LearningResource> getSampleExercises() {
<<<<<<< HEAD
    return [];
=======
    return [
    
    ];
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  List<LearningResource> getSampleTutorials() {
    return [
      LearningResource(
        id: 'tut_001',
        title: 'Getting Started with Python',
        description: 'Step-by-step tutorial for beginners to start with Python',
        type: ResourceType.tutorial,
        url: 'https://realpython.com/python-basics',
        difficulty: DifficultyLevel.beginner,
        rating: 4.8,
        reviewCount: 4500,
        tags: ['beginner', 'getting-started', 'tutorial'],
        author: 'Real Python',
        publishedDate: DateTime(2024, 1, 1),
        language: 'en',
        source: 'Real Python',
      ),
      LearningResource(
        id: 'tut_002',
        title: 'Building Microservices with Python',
        description: 'Learn how to build scalable microservices architecture',
        type: ResourceType.tutorial,
        url: 'https://example.com/microservices',
        difficulty: DifficultyLevel.advanced,
        rating: 4.7,
        reviewCount: 2200,
        tags: ['microservices', 'architecture', 'advanced'],
        author: 'Architecture Experts',
        publishedDate: DateTime(2024, 3, 20),
        language: 'en',
        source: 'Tech Blog',
      ),
    ];
  }

  List<LearningResource> getSampleInteractiveResources() {
<<<<<<< HEAD
    return [];
=======
    return [
  
    ];
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  List<LearningResource> getAllSampleResources() {
    return [
      ...getSampleVideoResources(),
      ...getSampleDocumentation(),
      ...getSampleExercises(),
      ...getSampleTutorials(),
      ...getSampleInteractiveResources(),
    ];
  }
}
