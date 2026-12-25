/// A class of a training centre, as its students see it.
class SchoolClass {
  const SchoolClass({
    required this.id,
    required this.name,
    required this.teacherName,
    required this.language,
    required this.isArchived,
    this.deleteAt,
  });

  final String id;
  final String name;
  final String teacherName;

  /// Programming language, such as `Python`.
  final String language;

  /// Its missions can be read, but not answered.
  final bool isArchived;

  /// Set when the class has no teacher left and will be deleted.
  final DateTime? deleteAt;
}

/// A lesson of a class, with the missions that belong to it.
class ClassSession {
  const ClassSession(
      {required this.id, required this.title, required this.date});

  final String id;
  final String title;
  final DateTime date;
}

/// What the server says about a class code. Matches `findClass` and
/// `withCodeLimit` in `functions/src`.
enum ClassCodeStatus {
  open,
  joined,
  closed,
  removed,
  ownClass,
  notFound,
  tooMany,
}

/// What a student sees before they join.
class ClassPreview {
  const ClassPreview({
    required this.status,
    this.classId = '',
    this.className = '',
    this.teacherName = '',
    this.centreName = '',
    this.language = '',
    this.wasMember = false,
  });

  final ClassCodeStatus status;
  final String classId;
  final String className;
  final String teacherName;
  final String centreName;
  final String language;

  /// Their earlier work becomes visible to the teacher again.
  final bool wasMember;
}
