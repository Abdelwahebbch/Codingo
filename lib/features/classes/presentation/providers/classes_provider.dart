import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/services/notifications.dart';
import 'package:pfe_test/features/auth/presentation/providers/auth_provider.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/domain/services/class_code.dart';
import 'package:pfe_test/features/classes/domain/usecases/classes_usecases.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';

/// Where a link or a notification leads.
sealed class ClassDestination {
  const ClassDestination();
}

class JoinDestination extends ClassDestination {
  const JoinDestination(this.code);
  final String code;
}

class ClassPageDestination extends ClassDestination {
  const ClassPageDestination(this.classId);
  final String classId;
}

/// One class of the student with what is known of it so far.
class ClassView {
  ClassView(this.id);

  final String id;
  SchoolClass? info;

  /// Null until loaded.
  List<ClassSession>? sessions;
  List<ClassMission>? missions;

  bool get isLoaded => info != null && sessions != null && missions != null;
  int get finished => missions?.where((m) => m.isFinished).length ?? 0;
  int get total => missions?.length ?? 0;

  final _subscriptions = <StreamSubscription<Object?>>[];

  void _cancel() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }
}

/// The student's classes, live, and the answers on their way to the server.
class ClassesProvider extends ChangeNotifier {
  ClassesProvider({
    required AuthProvider authProvider,
    required WatchClasses watchClasses,
    required ManageMembership membership,
    required this.help,
    required SendClassAnswer sendAnswer,
    required Notifications notifications,
    required void Function(int xp) onXpEarned,
  })  : _authProvider = authProvider,
        _watch = watchClasses,
        _membership = membership,
        _send = sendAnswer,
        _notifications = notifications,
        _onXpEarned = onXpEarned {
    _authProvider.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthProvider _authProvider;
  final WatchClasses _watch;
  final ManageMembership _membership;
  final GetClassHelp help;
  final SendClassAnswer _send;
  final Notifications _notifications;
  final void Function(int xp) _onXpEarned;

  String? _userId;
  bool _isDisposed = false;
  StreamSubscription<Object?>? _ids;

  /// Listens again after an error; see [_onError].
  Timer? _relisten;
  int _relistens = 0;

  final _classes = <String, ClassView>{};
  bool _isLoaded = false;

  /// Whether the list of classes is known.
  bool get isLoaded => _isLoaded;

  /// The server cannot be reached, as far as is known.
  bool get isOffline => _isOffline;
  bool _isOffline = false;

  List<ClassView> get classes => _classes.values.toList()
    ..sort((a, b) {
      final open = (a.info?.isArchived ?? false ? 1 : 0)
          .compareTo(b.info?.isArchived ?? false ? 1 : 0);
      if (open != 0) return open;
      return (a.info?.name ?? '').compareTo(b.info?.name ?? '');
    });

  ClassView? classById(String id) => _classes[id];

  ClassMission? mission(String classId, String missionId) =>
      _classes[classId]?.missions?.where((m) => m.id == missionId).firstOrNull;

  /// Missions the student can work on now, in all classes.
  int get openMissions => _classes.values
      .where((view) => view.info != null && !view.info!.isArchived)
      .fold(0, (sum, view) => sum + view.total - view.finished);

  // -------------------------------------------------------------- session

  void _onAuthChanged() {
    final userId = _authProvider.status == AuthStatus.authenticated
        ? _authProvider.currentUser?.id
        : null;
    if (userId == _userId) {
      // Also when the app starts signed out: the last try may have failed.
      if (_authProvider.status == AuthStatus.unauthenticated) {
        _notifications.forgetPhone();
      }
      return;
    }
    _stop();
    _userId = userId;
    if (userId == null) {
      _notifications.forgetPhone();
    } else {
      _start(userId);
      _loadUnsent(userId);
    }
    _notify();
  }

  void _start(String userId) {
    _ids = _watch.ids(userId).listen((ids) {
      if (ids == null) return _setOffline();
      final isFirst = !_isLoaded;
      _isOffline = false;
      _isLoaded = true;
      for (final id in _classes.keys.toList()) {
        if (!ids.contains(id)) _classes.remove(id)!._cancel();
      }
      for (final id in ids) {
        _watchClass(id, userId);
      }
      if (isFirst && ids.isNotEmpty) _notifications.refresh();
      _notify();
    }, onError: _onError);
  }

  void _watchClass(String id, String userId) {
    final view = _classes[id] ??= ClassView(id);
    if (view._subscriptions.isNotEmpty) return;
    void listen<T>(Stream<T> stream, void Function(T value) save) {
      view._subscriptions.add(stream.listen((value) {
        save(value);
        _notify();
      }, onError: _onError));
    }

    listen(_watch.one(id), (info) => view.info = info ?? view.info);
    listen(_watch.sessions(id), (all) {
      if (all == null) return _setOffline();
      view.sessions = all..sort((a, b) => b.date.compareTo(a.date));
    });
    listen(_watch.missions(id, userId), (all) {
      if (all == null) return _setOffline();
      view.missions = all
        ..sort((a, b) {
          final concept = a.conceptName.compareTo(b.conceptName);
          if (concept != 0) return concept;
          final level = a.difficulty.compareTo(b.difficulty);
          return level != 0 ? level : a.title.compareTo(b.title);
        });
    });
  }

  void _setOffline() {
    _isOffline = true;
    _notify();
  }

  /// Mostly a class that ended for the student while its rows were watched.
  /// One refused listener can silence the others on the same connection, so
  /// all of them start again.
  void _onError(Object error) {
    debugPrint('ClassesProvider - watching failed: $error');
    if (_relisten?.isActive ?? false) return;
    final seconds = 1 << (_relistens < 8 ? _relistens++ : 8);
    _relisten = Timer(Duration(seconds: seconds), _listenAgain);
  }

  /// Keeps what is on the screen until the new data arrives.
  void _listenAgain() {
    final userId = _userId;
    if (userId == null || _isDisposed) return;
    _relisten?.cancel();
    _ids?.cancel();
    for (final view in _classes.values) {
      view._cancel();
    }
    _start(userId);
  }

  void _stop() {
    _retry?.cancel();
    _relisten?.cancel();
    _relistens = 0;
    _ids?.cancel();
    _ids = null;
    for (final view in _classes.values) {
      view._cancel();
    }
    _classes.clear();
    _isLoaded = false;
    _isOffline = false;
    _unsent.clear();
    _failures.clear();
    _sending.clear();
    _outcomes.clear();
  }

  /// Loads everything again and sends what is waiting.
  Future<void> refresh() async {
    _relistens = 0;
    _listenAgain();
    await sendWaiting();
  }

  /// The app is on the screen again.
  void onResumed() {
    if (_relisten?.isActive ?? false) _listenAgain();
    sendWaiting();
  }

  // ----------------------------------------------------------- membership

  Future<ClassPreview> preview(String code) => _membership.preview(code);

  Future<({ClassCodeStatus status, String? classId})> join(
      String code, String name) async {
    final result = await _membership.join(code, name);
    final (:status, :classId) = result;
    final userId = _userId;
    // Without waiting for the list, so the class can be opened right away.
    if (status == ClassCodeStatus.joined && classId != null && userId != null) {
      _watchClass(classId, userId);
      _notify();
    }
    return result;
  }

  Future<void> leave(String classId) async {
    // First, because its rows are refused from the moment the student is out.
    _classes[classId]?._cancel();
    try {
      await _membership.leave(classId);
      _classes.remove(classId);
      _notify();
    } catch (_) {
      final userId = _userId;
      if (userId != null && _classes.containsKey(classId)) {
        _watchClass(classId, userId);
      }
      rethrow;
    }
  }

  /// Whether the user teaches or manages classes on the website.
  Future<bool> isInCentre() async {
    final userId = _userId;
    return userId != null && await _membership.isInCentre(userId);
  }

  // -------------------------------------------------------------- answers

  final _unsent = <String, PendingAnswer>{};
  final _failures = <String, Failure>{};
  final _sending = <String>{};
  final _outcomes = <String, SendOutcome>{};
  Timer? _retry;
  int _retries = 0;

  /// The answer of a mission that the server does not have yet.
  PendingAnswer? unsentAnswer(String missionId) => _unsent[missionId];

  /// Why it was not sent the last time.
  Failure? unsentBecause(String missionId) => _failures[missionId];
  bool isSending(String missionId) => _sending.contains(missionId);
  List<PendingAnswer> get unsentAnswers => _unsent.values.toList();

  /// The outcome of an answer, for the screen to show once.
  SendOutcome? takeOutcome(String missionId) => _outcomes.remove(missionId);

  Future<void> _loadUnsent(String userId) async {
    try {
      final answers = await _send.load(userId);
      if (_userId != userId || _isDisposed) return;
      for (final answer in answers) {
        _unsent.putIfAbsent(answer.missionId, () => answer);
      }
      _notify();
      sendWaiting();
    } catch (e) {
      debugPrint('ClassesProvider - loading unsent answers failed: $e');
    }
  }

  /// Sends an answer. Does nothing while another one of the mission waits.
  Future<void> submit(ClassMission mission, Object answer, int activeSeconds) {
    if (_unsent.containsKey(mission.id)) return Future.value();
    return _sendNow(_unsent[mission.id] = PendingAnswer(
      attemptId: _send.newAttemptId(),
      classId: mission.classId,
      missionId: mission.id,
      missionTitle: mission.title,
      // A copy: the widgets go on changing their list.
      answer: answer is List<String> ? List.of(answer) : answer,
      activeSeconds: activeSeconds,
    ));
  }

  /// Sends the waiting answer of a mission again.
  Future<void> resend(String missionId) async {
    final answer = _unsent[missionId];
    if (answer != null) await _sendNow(answer);
  }

  /// Tries all waiting answers again, one after the other.
  Future<void> sendWaiting() async {
    for (final answer in _unsent.values.toList()) {
      final failure = _failures[answer.missionId];
      // The same day's limit or an archived class will not have changed.
      if (failure is RefusedFailure && failure.reason != 'aiFailed') continue;
      await resend(answer.missionId);
    }
  }

  /// Gives up an answer that was not sent, to write another one.
  Future<void> discard(String missionId) async {
    final userId = _userId;
    if (userId == null || isSending(missionId)) return;
    _unsent.remove(missionId);
    _failures.remove(missionId);
    _notify();
    await _send.discard(userId, missionId);
  }

  /// Removes what is stored on the phone for a deleted account.
  Future<void> forgetAccount(String userId) => _send.discardAll(userId);

  Future<void> _sendNow(PendingAnswer answer) async {
    final userId = _userId;
    final missionId = answer.missionId;
    if (userId == null || !_sending.add(missionId)) return;
    _notify();
    SendOutcome outcome;
    try {
      outcome = await _send(userId, answer);
    } catch (e) {
      debugPrint('ClassesProvider - sending failed: $e');
      outcome = AnswerNotSent(ServerFailure('$e'));
    }
    // Signed out meanwhile: a stored answer waits for the same user.
    if (_userId != userId || _isDisposed) return;
    _sending.remove(missionId);
    _outcomes[missionId] = outcome;
    switch (outcome) {
      case AnswerNotSent(:final failure):
        _failures[missionId] = failure;
        _retryLater();
      case AnswerGraded(:final result):
        _unsent.remove(missionId);
        _failures.remove(missionId);
        _retries = 0;
        if (result.xp > 0) _onXpEarned(result.xp);
      case AnswerRefused():
        _unsent.remove(missionId);
        _failures.remove(missionId);
    }
    _notify();
  }

  void _retryLater() {
    if (!_failures.values.any((f) => f is NetworkFailure)) return;
    if (_retry?.isActive ?? false) return;
    final seconds = 10 << (_retries < 5 ? _retries++ : 5);
    _retry = Timer(Duration(seconds: seconds), sendWaiting);
  }

  Future<List<ChatMessage>> conversation(ClassMission mission) =>
      help.conversation(mission, _userId!);

  // ------------------------------------------------ links, notifications

  ClassDestination? _destination;

  /// Set by a link or a notification until the dashboard opens it, so it
  /// survives signing in and the onboarding.
  bool get isJoiningByLink => _destination is JoinDestination;

  ClassDestination? takeDestination() {
    final destination = _destination;
    _destination = null;
    return destination;
  }

  void openLink(Uri link) {
    final code = classCodeIn(link.toString());
    if (code == null) return;
    _destination = JoinDestination(code);
    _notify();
  }

  void openClass(String classId) {
    _destination = ClassPageDestination(classId);
    _notify();
  }

  Future<bool> areNotificationsOn() => _notifications.areOn();

  /// Returns whether they are on afterwards.
  Future<bool> setNotifications(bool on) async {
    if (on) return _notifications.turnOn();
    await _notifications.turnOff();
    return false;
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _authProvider.removeListener(_onAuthChanged);
    _stop();
    super.dispose();
  }
}
