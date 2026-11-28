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

  /// Whether the member has submitted the final quiz answers.
  bool isSubmit;

  double get accuracy {
    if (totalAnswers == 0) return 0;
    return (correctAnswers / totalAnswers) * 100;
  }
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
    this.currentMissionIndex = 0,
    this.isActive = true,
    this.isStarted = false,
    this.startedAt,
    this.endedAt,
    this.difficulty = 'intermediate',
    this.gameMode = 'quiz',
    this.totalRounds = 5,
    this.isPublic = false,
    this.nbMembers = 1,
  }) : members = members ?? [];

  String partyId;
  String partyCode;
  String partyName;
  String hostId;
  String hostName;
  List<PartyMember> members;
  int maxMembers;
  int currentMissionIndex;
  bool isActive;
  bool isStarted;
  bool isPublic;
  DateTime? startedAt;
  DateTime? endedAt;

  /// beginner, intermediate or advanced.
  String difficulty;

  /// quiz, missions or mixed.
  String gameMode;
  int totalRounds;

  /// Member count reported by the backend for parties we have not joined.
  int nbMembers;

  bool get isFull => members.length >= maxMembers || nbMembers >= maxMembers;

  bool get canStart => members.length >= 2 && members.every((m) => m.isReady);

  int get memberCount => members.length;

  PartyMember? getHostMember() {
    for (final m in members) {
      if (m.userId == hostId) return m;
    }
    return null;
  }
}
