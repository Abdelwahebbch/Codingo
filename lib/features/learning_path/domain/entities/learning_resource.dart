/// Enum for resource types
enum ResourceType {
  video,
  documentation,
  exercise,
  article,
  tutorial,
  webinar,
  book,
  interactive,
}

/// Enum for difficulty levels
enum DifficultyLevel {
  beginner,
  intermediate,
  advanced,
  expert,
}

/// A learning resource (video, documentation, tutorial, ...).
class LearningResource {
  final String id;
  final String title;
  final String description;
  final ResourceType type;
  final String url;
  final String? thumbnailUrl;
  final Duration? duration; // For videos
  final int? pageCount; // For books/PDFs
  final DifficultyLevel difficulty;
  final double rating; // 0-5 stars
  final int reviewCount;
  final List<String> tags;
  final String author;
  final DateTime publishedDate;
  final bool isBookmarked;
  final bool isCompleted;
  final int? completionPercentage;
  final String language; // e.g., 'en', 'fr'
  final bool isPremium;
  final String source; // e.g., 'YouTube', 'Udemy', 'Official Docs'

  LearningResource({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.url,
    this.thumbnailUrl,
    this.duration,
    this.pageCount,
    required this.difficulty,
    required this.rating,
    required this.reviewCount,
    required this.tags,
    required this.author,
    required this.publishedDate,
    this.isBookmarked = false,
    this.isCompleted = false,
    this.completionPercentage,
    required this.language,
    this.isPremium = false,
    required this.source,
  });

  String get typeLabel {
    switch (type) {
      case ResourceType.video:
        return '🎥 Video';
      case ResourceType.documentation:
        return '📚 Documentation';
      case ResourceType.exercise:
        return '💪 Exercise';
      case ResourceType.article:
        return '📄 Article';
      case ResourceType.tutorial:
        return '🎓 Tutorial';
      case ResourceType.webinar:
        return '🎤 Webinar';
      case ResourceType.book:
        return '📖 Book';
      case ResourceType.interactive:
        return '🎮 Interactive';
    }
  }

  String get difficultyLabel {
    switch (difficulty) {
      case DifficultyLevel.beginner:
        return 'Beginner';
      case DifficultyLevel.intermediate:
        return 'Intermediate';
      case DifficultyLevel.advanced:
        return 'Advanced';
      case DifficultyLevel.expert:
        return 'Expert';
    }
  }

  String get durationLabel {
    if (duration == null) return '';
    final hours = duration!.inHours;
    final minutes = duration!.inMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}
