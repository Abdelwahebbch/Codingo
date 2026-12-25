import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/error/firebase_error_mapper.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/classes/data/datasources/classes_remote_data_source.dart';
import 'package:pfe_test/features/classes/data/datasources/pending_answers_local_data_source.dart';
import 'package:pfe_test/features/classes/data/models/class_models.dart';
import 'package:pfe_test/features/classes/domain/entities/class_answer.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoFunctions implements CloudFunctionsClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A row as `newAssignment` in functions/src/class_missions.js writes it.
Map<String, dynamic> _copy(String uid, {bool withdrawn = false}) => {
      'missionId': 'm1',
      'uid': uid,
      'classId': 'k1',
      'sessionId': 's1',
      'conceptId': 'c1',
      'conceptName': 'Loops',
      'title': 'T',
      'description': 'D',
      'type': 'ordering',
      'difficulty': 5,
      'points': 100,
      'initialCode': '',
      'options': ['b', 'a'],
      'hintCount': 2,
      'dueAt': Timestamp.fromDate(DateTime.utc(2027, 1, 10, 17)),
      'publishedAt': Timestamp.now(),
      'assignedAt': Timestamp.now(),
      'hidden': false,
      'withdrawn': withdrawn,
      'startedAt': null,
      'attempts': 1,
      'attemptIds': ['x'],
      'failed': 1,
      'firstTry': false,
      'triesToSolve': null,
      'mistakes': {'m': 'label'},
      'hintsUsed': 0,
      'tutorUsed': false,
      'solvedAt': null,
      'gaveUpAt': null,
      'xpGiven': 0,
    };

void main() {
  test('reads only the own missions that still count', () async {
    final firestore = FakeFirebaseFirestore();
    final remote =
        ClassesRemoteDataSource(FirestoreDatabase(firestore), _NoFunctions());
    final rows = firestore.collection('class_assignments');
    await rows.doc('m1_ada').set(_copy('ada'));
    await rows.doc('m2_ada').set(_copy('ada', withdrawn: true));
    await rows.doc('m1_bob').set(_copy('bob'));

    final missions = (await remote.watchMissions('k1', 'ada').first)!;
    final mission = missions.single;
    expect(mission.type, MissionType.ordering);
    expect(mission.options, ['b', 'a']);
    expect(mission.dueAt!.toUtc(), DateTime.utc(2027, 1, 10, 17));
    expect((mission.failed, mission.isFinished), (1, false));
    // No code, so no empty editor.
    expect(mission.toMission().initialCode, isNull);
  });

  test('unsent answers come back as they were', () async {
    SharedPreferences.setMockInitialValues({});
    final local = PendingAnswersLocalDataSource();
    PendingAnswer answer(Object value) => PendingAnswer(
        attemptId: 'a1',
        classId: 'k1',
        missionId: value is List ? 'list' : 'text',
        missionTitle: 'T',
        answer: value,
        activeSeconds: 7);
    for (final value in <Object>[
      'été\n  "x"',
      ['b', 'a']
    ]) {
      final it = answer(value);
      await local.save('ada', it.missionId, PendingAnswerModel.toMap(it));
      await local.save('bob', it.missionId, PendingAnswerModel.toMap(it));
    }
    final loaded =
        (await local.load('ada')).map(PendingAnswerModel.fromMap).toList();
    expect({
      for (final it in loaded) it.missionId: it.answer
    }, {
      'text': 'été\n  "x"',
      'list': ['b', 'a']
    });
    expect(loaded.first.attemptId, 'a1');
    await local.removeAll('ada');
    expect(await local.load('ada'), isEmpty);
    expect(await local.load('bob'), hasLength(2));
  });

  test('a reason of the server is kept, a lost connection is not one', () {
    Failure map(String code, [Object? details]) => mapFirebaseException(
        FirebaseFunctionsException(message: 'm', code: code, details: details));
    expect(
        map('failed-precondition', {'reason': 'alreadySolved'}),
        isA<RefusedFailure>()
            .having((f) => f.reason, 'reason', 'alreadySolved'));
    expect(map('permission-denied'), isA<UnauthorizedFailure>());
    expect(map('unavailable'), isA<NetworkFailure>());
  });

  test('the answer of each kind of mission', () {
    List<Object> of(Map<String, dynamic> key) {
      final it = ClassSolutionModel.fromMap(key);
      return [it.code, it.lines];
    }

    expect(of({'sampleSolution': 'print(1)', 'correctOptions': []}),
        ['print(1)', <String>[]]);
    expect(
        of({
          'solution': 'a',
          'correctOptions': ['a'],
          'correctOrder': []
        }),
        [
          '',
          ['a']
        ]);
    expect(
        of({
          'solution': '',
          'correctOrder': ['a', 'b']
        }),
        [
          '',
          ['a', 'b']
        ]);
    expect(of({'solution': '42'}), [
      '',
      ['42']
    ]);
  });
}
