import 'package:pfe_test/features/missions/data/datasources/tutor_remote_data_source.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';
import 'package:pfe_test/features/missions/domain/repositories/tutor_repository.dart';
import 'package:pfe_test/features/profile/domain/entities/user_progress.dart';

class TutorRepositoryImpl implements TutorRepository {
  TutorRepositoryImpl(this._remote);

  final TutorRemoteDataSource _remote;

  @override
  Future<String> askTutor({
    required UserProgress user,
    required Mission mission,
    required String question,
  }) {
    return _remote.askTutor(user: user, mission: mission, question: question);
  }

  @override
  Future<bool> reviewAnswer({
    required UserProgress user,
    required Mission mission,
    required Object? answer,
  }) {
    return _remote.checkAnswer(user: user, mission: mission, answer: answer);
  }
}
