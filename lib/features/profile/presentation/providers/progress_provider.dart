import 'dart:async';

import 'package:flutter/foundation.dart';
<<<<<<< HEAD
import 'package:pfe_test/core/cache/cache_manager.dart';
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
import 'package:pfe_test/features/auth/domain/entities/app_user.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/learning_path/domain/entities/learning_path.dart';
import 'package:pfe_test/features/learning_path/domain/usecases/learning_path_usecases.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/services/mission_scoring.dart';
import 'package:pfe_test/features/missions/domain/usecases/mission_usecases.dart';
import 'package:pfe_test/features/onboarding/domain/usecases/onboarding_usecases.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';
import 'package:pfe_test/features/profile/domain/usecases/load_user_session.dart';
import 'package:pfe_test/features/profile/domain/usecases/profile_usecases.dart';

/// Session state of the signed-in learner: profile, daily missions, goals
/// and learning path. Reloads when the user signs in and clears on sign-out.
class ProgressProvider extends ChangeNotifier {
  ProgressProvider({
    required AuthProvider authProvider,
    required LoadUserSession loadUserSession,
    required CompleteOnboarding completeOnboarding,
    required UpdateUserGoals updateUserGoals,
    required UpdateEducationPeriod updateEducationPeriod,
    required AddPoints addPoints,
    required AddExperience addExperience,
    required UpdateProfile updateProfile,
    required UpdateProgrammingLanguage updateProgrammingLanguage,
    required CheckMissionAnswer checkMissionAnswer,
    required AskTutor askTutor,
    required UseAiHint useAiHint,
    required AppendConversationMessage appendConversationMessage,
    required CompleteMission completeMission,
    required SurrenderMission surrenderMission,
    required RecordMissionFailure recordMissionFailure,
    required SaveLearningPath saveLearningPath,
    required CompleteLearningPathMission completeLearningPathMission,
<<<<<<< HEAD
    CacheManager? cache,
  })  : _cache = cache,
        _authProvider = authProvider,
=======
  })  : _authProvider = authProvider,
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
        _loadUserSession = loadUserSession,
        _completeOnboarding = completeOnboarding,
        _updateUserGoals = updateUserGoals,
        _updateEducationPeriod = updateEducationPeriod,
        _addPoints = addPoints,
        _addExperience = addExperience,
        _updateProfile = updateProfile,
        _updateProgrammingLanguage = updateProgrammingLanguage,
        _checkMissionAnswer = checkMissionAnswer,
        _askTutor = askTutor,
        _useAiHint = useAiHint,
        _appendConversationMessage = appendConversationMessage,
        _completeMission = completeMission,
        _surrenderMission = surrenderMission,
        _recordMissionFailure = recordMissionFailure,
        _saveLearningPath = saveLearningPath,
        _completeLearningPathMission = completeLearningPathMission {
    _authProvider.addListener(_onAuthChanged);
    if (_authProvider.status == AuthStatus.authenticated) {
      // Report loading right away so [waitUntilLoaded] does not complete
      // before the deferred load starts.
      _isLoading = true;
      Future.microtask(init);
    }
  }

  final AuthProvider _authProvider;
<<<<<<< HEAD
  final CacheManager? _cache;
=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  final LoadUserSession _loadUserSession;
  final CompleteOnboarding _completeOnboarding;
  final UpdateUserGoals _updateUserGoals;
  final UpdateEducationPeriod _updateEducationPeriod;
  final AddPoints _addPoints;
  final AddExperience _addExperience;
  final UpdateProfile _updateProfile;
  final UpdateProgrammingLanguage _updateProgrammingLanguage;
  final CheckMissionAnswer _checkMissionAnswer;
  final AskTutor _askTutor;
  final UseAiHint _useAiHint;
  final AppendConversationMessage _appendConversationMessage;
  final CompleteMission _completeMission;
  final SurrenderMission _surrenderMission;
  final RecordMissionFailure _recordMissionFailure;
  final SaveLearningPath _saveLearningPath;
  final CompleteLearningPathMission _completeLearningPathMission;

  AuthProvider get authProvider => _authProvider;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  AuthStatus _status = AuthStatus.uninitialized;
  AuthStatus get status => _status;

  UserProgress progress = UserProgress.empty();
  bool isFirstLogin = false;
  LearningPath? path;
  Map<String, dynamic>? userGoals;

  bool _isInitializing = false;

  AppUser get _user => _authProvider.currentUser!;
  String get _userId => _user.id;

  MissionParams _missionParams(String missionId) =>
      MissionParams(userId: _userId, user: progress, missionId: missionId);

  void _onAuthChanged() {
    switch (_authProvider.status) {
      case AuthStatus.authenticated:
        init();
      case AuthStatus.unauthenticated:
        _clearData();
      case AuthStatus.uninitialized:
        break;
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onAuthChanged);
    super.dispose();
  }

  Future<void> init() async {
    if (_isInitializing) return;
    _isInitializing = true;
    _isLoading = true;
    notifyListeners();
    try {
      await getUserInfo();
      _status = AuthStatus.authenticated;
    } catch (e) {
      debugPrint('ProgressProvider.init - error: $e');
      _status = AuthStatus.unauthenticated;
    } finally {
      _isLoading = false;
      _isInitializing = false;
      notifyListeners();
    }
  }

  /// Completes once the session is no longer loading.
  Future<void> waitUntilLoaded() {
    if (!_isLoading) return Future.value();
    final completer = Completer<void>();
    void listener() {
      if (!_isLoading && !completer.isCompleted) {
        removeListener(listener);
        completer.complete();
      }
    }

    addListener(listener);
    return completer.future;
  }

  void _clearData() {
    progress = UserProgress.empty();
    path = null;
    userGoals = null;
    isFirstLogin = false;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Reloads the profile, missions, goals and learning path.
<<<<<<< HEAD
  /// Reloads the session from the network, bypassing cached data (for
  /// pull-to-refresh). Throws when offline; the current data is kept.
  Future<void> refresh() {
    final cache = _cache;
    return cache == null ? getUserInfo() : cache.fresh(getUserInfo);
  }

=======
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  Future<void> getUserInfo() async {
    try {
      final session = await _loadUserSession(LoadUserSessionParams(
          userId: _userId, username: _user.name, email: _user.email));
      progress = session.progress;
      if (session.isFirstLogin) isFirstLogin = true;
      if (session.goals != null) userGoals = session.goals;
      if (session.learningPath != null) path = session.learningPath;
    } catch (e) {
      debugPrint('ProgressProvider.getUserInfo - error: $e');
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- goals

  Future<void> completeOnboarding(
    Map<String, String> data,
    DateTime? startDate,
    DateTime? endDate,
  ) async {
    userGoals = data;
    try {
      progress.missions = await _completeOnboarding(CompleteOnboardingParams(
        userId: _userId,
        username: _user.name,
        answers: data,
        language: progress.progLanguage,
        startDate: startDate,
        endDate: endDate,
      ));
      notifyListeners();
    } catch (e) {
      debugPrint('ProgressProvider.completeOnboarding - error: $e');
      rethrow;
    }
  }

  Future<void> updateUserGoals(Map<String, String> data) async {
<<<<<<< HEAD
    await _updateUserGoals(
        UpdateUserGoalsParams(userId: _userId, answers: data));
=======
    await _updateUserGoals(UpdateUserGoalsParams(userId: _userId, answers: data));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    userGoals = data;
    notifyListeners();
  }

  Future<void> fixEducationTime(DateTime? startDate, DateTime? endDate) {
    return _updateEducationPeriod(UpdateEducationPeriodParams(
        userId: _userId, startDate: startDate, endDate: endDate));
  }

  // -------------------------------------------------------------- profile

  Future<void> updateUserPoints(int points) async {
    await _addPoints(
        AddPointsParams(userId: _userId, user: progress, points: points));
    notifyListeners();
  }

  Future<void> updateXp(int xp) async {
<<<<<<< HEAD
    final future = _addExperience(
        AddPointsParams(userId: _userId, user: progress, points: xp));
=======
    final future =
        _addExperience(AddPointsParams(userId: _userId, user: progress, points: xp));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    notifyListeners();
    await future;
  }

<<<<<<< HEAD
  Future<void> updateProfile(
      String imagePath, String userName, String bio) async {
=======
  Future<void> updateProfile(String imagePath, String userName, String bio) async {
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    await _updateProfile(UpdateProfileParams(
      userId: _userId,
      user: progress,
      imagePath: imagePath,
      username: userName,
      bio: bio,
    ));
    notifyListeners();
  }

  Future<void> updateLanguageSelected(String languageSelected) async {
    await _updateProgrammingLanguage(UpdateProgrammingLanguageParams(
<<<<<<< HEAD
        userId: _userId, user: progress, language: languageSelected));
=======
        userId: _userId,
        user: progress,
        language: languageSelected));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    notifyListeners();
  }

  /// Marks the newly earned badges as announced.
  void emptyShowingBadges() {
    progress.showingBadges = [];
    notifyListeners();
  }

  // ------------------------------------------------------------- missions

  /// Grades [answer] (locally or by the AI, depending on the mission).
  Future<bool> checkAnswer(Mission mission, Object? answer) {
<<<<<<< HEAD
    return _checkMissionAnswer(CheckMissionAnswerParams(
        user: progress, mission: mission, answer: answer));
=======
    return _checkMissionAnswer(
        CheckMissionAnswerParams(user: progress, mission: mission, answer: answer));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  /// Performance rate of the current attempt at [mission].
  double missionRate(Mission mission) =>
      MissionScoring.performanceRate(mission, progress);

  Future<String> askTutor(Mission mission, String question) {
    return _askTutor(
        AskTutorParams(user: progress, mission: mission, question: question));
  }

  Future<void> updateMissionAiPoints(String missionId) async {
    await _useAiHint(_missionParams(missionId));
    notifyListeners();
  }

  Future<void> addToConversation(Mission mission, String role, String message) {
    return _appendConversationMessage(AppendConversationMessageParams(
<<<<<<< HEAD
        mission: mission, message: ChatMessage(role: role, message: message)));
=======
        mission: mission,
        message: ChatMessage(role: role, message: message)));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
  }

  /// Records a solved daily mission. [solution] is the code or output to
  /// store with it, if any.
  Future<void> completeMission(String missionId, double rate,
      {String? solution}) async {
    await _completeMission(CompleteMissionParams(
      userId: _userId,
      user: progress,
      missionId: missionId,
      rate: rate,
      solution: solution,
    ));
    notifyListeners();
  }

  Future<void> surrenderMission(String missionId) async {
    await _surrenderMission(_missionParams(missionId));
    notifyListeners();
  }

  Future<void> recordMissionFailure(String missionId) async {
    await _recordMissionFailure(_missionParams(missionId));
    notifyListeners();
  }

  // -------------------------------------------------------- learning path

  Future<void> saveLearningPath() async {
    await _saveLearningPath(path!);
    notifyListeners();
  }

  Future<void> completeLearningPathMission(Mission mission) {
    final future = _completeLearningPathMission(mission);
    notifyListeners();
    return future;
  }
}
