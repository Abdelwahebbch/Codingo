class PartyMember {
  PartyMember({
    required this.userId,
    required this.username,
    required this.imageId,
    required this.joinedAt,
    this.score = 0,
    this.correctAnswers = 0,
    this.totalAnswers = 0,
    this.isReady = false,
    this.isSubmit = false,
  });

  String userId;
  String username;
  String imageId;
  int score;
  int correctAnswers;
  int totalAnswers;
  bool isReady;
  DateTime joinedAt;

  /// Whether the member has finished the current game.
  bool isSubmit;

  double get accuracy {
    if (totalAnswers == 0) return 0;
    return (correctAnswers / totalAnswers) * 100;
  }

  PartyMember copy() => PartyMember(
        userId: userId,
        username: username,
        imageId: imageId,
        joinedAt: joinedAt,
        score: score,
        correctAnswers: correctAnswers,
        totalAnswers: totalAnswers,
        isReady: isReady,
        isSubmit: isSubmit,
      );
}

class Party {
  Party({
    required this.partyId,
    required this.partyCode,
    required this.partyName,
    required this.hostId,
    required this.hostName,
    List<PartyMember>? members,
    this.maxMembers = 8,
    this.isStarted = false,
    this.gameId = '',
    this.startedAt,
    this.endedAt,
    this.difficulty = 'intermediate',
    this.totalRounds = 5,
    this.isPublic = false,
    this.nbMembers = 1,
  }) : members = members ?? [];

  /// Time to answer one question.
  static const answerTime = Duration(seconds: 30);

  /// How long the correct answer is shown before the next question.
  static const revealTime = Duration(seconds: 3);

  String partyId;
  String partyCode;
  String partyName;

  /// Changes when the host leaves a started game: another player takes over.
  String hostId;
  String hostName;
  List<PartyMember> members;
  int maxMembers;
  bool isStarted;

  /// The current or last game. Empty before the first one.
  String gameId;
  bool isPublic;
  DateTime? startedAt;
  DateTime? endedAt;

  /// beginner, intermediate or advanced.
  String difficulty;
  int totalRounds;

  /// Member count reported by the backend for parties we have not joined.
  int nbMembers;

  bool get isFull => members.length >= maxMembers || nbMembers >= maxMembers;

  bool get canStart => members.length >= 2 && members.every((m) => m.isReady);

  int get memberCount => members.length;

  /// Whether a game is being played, at [now]. Players who lost their
  /// connection are waited for during [grace].
  bool isPlaying(DateTime now, {required Duration grace}) {
    final start = startedAt;
    if (!isStarted || start == null) return false;
    if (members.every((m) => m.isSubmit)) return false;
    final length = (answerTime + revealTime) * totalRounds + grace;
    return now.isBefore(start.add(length));
  }
}
