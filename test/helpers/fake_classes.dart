import 'dart:async';

import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/services/notifications.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/classes/domain/entities/class_mission.dart';
import 'package:pfe_test/features/classes/domain/entities/school_class.dart';
import 'package:pfe_test/features/classes/domain/repositories/classes_repository.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

ClassMission classMission(
  String id, {
  String title = 'Count the turns',
  MissionType type = MissionType.singleChoice,
  int failed = 0,
  int hintsUsed = 0,
  DateTime? dueAt,
  DateTime? solvedAt,
  DateTime? gaveUpAt,
}) =>
    ClassMission(
      id: id,
      classId: 'k1',
      sessionId: 's1',
      conceptName: 'Loops',
      title: title,
      description: 'How often does the loop run?',
      type: type,
      difficulty: 2,
      points: 100,
      initialCode: type == MissionType.debug ? 'print(1' : '',
      options: type == MissionType.debug ? const [] : const ['3', '4'],
      hintCount: 2,
      failed: failed,
      hintsUsed: hintsUsed,
      dueAt: dueAt,
      solvedAt: solvedAt,
      gaveUpAt: gaveUpAt,
    );

/// A server with one class, `k1`. Streams give the current value, then every
/// value passed to [push].
class FakeClassesRepository implements ClassesRepository {
  List<String>? ids = const [];
  SchoolClass info = const SchoolClass(
      id: 'k1',
      name: 'Python on Saturday',
      teacherName: 'Tina',
      language: 'Python',
      isArchived: false);
  List<ClassSession> sessions = [
    ClassSession(id: 's1', title: 'Loops', date: DateTime(2027, 1, 10)),
  ];
  List<ClassMission> missions = [];

  final _changes = StreamController<void>.broadcast();

  /// Like Firestore when the student is out of the class: its missions are
  /// refused, and the other listeners get nothing any more.
  void refuseMissions() {
    ids = [];
    _refusals.add(null);
  }

  final _refusals = StreamController<void>.broadcast();

  /// Tells everyone who watches about changed fields.
  void push() => _changes.add(null);

  Stream<T> _watch<T>(T Function() value) async* {
    yield value();
    yield* _changes.stream.map((_) => value());
  }

  @override
  Stream<List<String>?> watchClassIds(String userId) => _watch(() => ids);
  @override
  Stream<SchoolClass?> watchClass(String classId) => _watch(() => info);
  @override
  Stream<List<ClassSession>?> watchSessions(String classId) =>
      _watch(() => List.of(sessions));
  @override
  Stream<List<ClassMission>?> watchMissions(String classId, String userId) =>
      Stream.multi((listener) {
        final subscriptions = [
          _watch(() => List.of(missions)).listen(listener.add),
          _refusals.stream
              .listen((_) => listener.addError(const UnauthorizedFailure())),
        ];
        listener.onCancel = () {
          for (final subscription in subscriptions) {
            subscription.cancel();
          }
        };
      });

  ClassPreview Function(String code) onPreview =
      (_) => const ClassPreview(status: ClassCodeStatus.notFound);
  final joined = <String>[];
  final left = <String>[];

  @override
  Future<ClassPreview> previewClass(String code) async => onPreview(code);
  @override
  Future<({ClassCodeStatus status, String? classId})> joinClass(
      String code, String name) async {
    joined.add('$code $name');
    ids = ['k1'];
    push();
    return (status: ClassCodeStatus.joined, classId: 'k1');
  }

  @override
  Future<void> leaveClass(String classId) async {
    left.add(classId);
    ids = [];
    push();
  }

  @override
  Future<bool> isInCentre(String userId) async => false;

  /// Answers that arrived, by attempt.
  final sent = <PendingAnswer>[];
  Future<AnswerResult> Function(PendingAnswer answer) onAnswer =
      (_) async => const AnswerResult(isCorrect: false);

  @override
  Future<AnswerResult> sendAnswer(PendingAnswer answer) {
    sent.add(answer);
    return onAnswer(answer);
  }

  final started = <String>[];
  final hintNumbers = <int>[];
  @override
  Future<void> startMission(String missionId) async => started.add(missionId);
  @override
  Future<List<String>> takeHints(String missionId, int number) async {
    hintNumbers.add(number);
    return ['Think', 'Count'].sublist(0, number);
  }

  @override
  Future<ClassSolution> giveUp(String missionId) async => const ClassSolution(
      code: '', lines: ['3'], explanation: 'The end is left out.');
  @override
  Future<String> askTutor(
          String missionId, String question, String attempt) async =>
      'Look at the end.';
  @override
  Future<List<ChatMessage>> getConversation(
          {required String classId,
          required String missionId,
          required String userId}) async =>
      const [];
}

/// The phone's storage; pass the same one again to play a restart.
class FakePendingAnswers implements PendingAnswersRepository {
  final stored = <String, Map<String, PendingAnswer>>{};
  int _next = 0;

  @override
  String newAttemptId() => 'attempt${_next++}';
  @override
  Future<List<PendingAnswer>> load(String userId) async =>
      [...?stored[userId]?.values];
  @override
  Future<void> save(String userId, PendingAnswer answer) async =>
      (stored[userId] ??= {})[answer.missionId] = answer;
  @override
  Future<void> remove(String userId, String missionId) async =>
      stored[userId]?.remove(missionId);
  @override
  Future<void> removeAll(String userId) async => stored.remove(userId);
}

class FakeNotifications implements Notifications {
  bool isOn = false;
  bool isAllowed = true;
  int forgotten = 0;

  @override
  Future<bool> areOn() async => isOn;
  @override
  Future<bool> turnOn() async => isOn = isAllowed;
  @override
  Future<void> turnOff() async => isOn = false;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> forgetPhone() async => forgotten++;
  @override
  Stream<String> get openedClasses => const Stream.empty();
}
