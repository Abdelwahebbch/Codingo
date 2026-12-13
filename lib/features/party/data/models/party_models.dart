import 'dart:convert';

import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

abstract final class PartyModel {
  static Party fromRow(DbRow row) {
    final data = row.data;
    return Party(
      partyId: row.id,
      partyCode: data['partyCode'],
      partyName: data['partyName'],
      hostId: data['hostId'],
      hostName: data['hostName'],
      maxMembers: data['maxMembers'] ?? 4,
      difficulty: data['difficulty'] ?? 'intermediate',
      totalRounds: data['totalRounds'] ?? 5,
      isStarted: data['isStarted'] ?? false,
      gameId: data['gameId'] ?? '',
      startedAt: DateTime.tryParse(data['startedAt'] ?? ''),
      isPublic: data['isPublic'] ?? false,
      nbMembers: data['memberCount'] ?? 1,
    );
  }
}

abstract final class PartyMemberModel {
  static PartyMember fromMap(Map<String, dynamic> data) {
    return PartyMember(
      userId: data['userId'],
      username: data['username'] ?? '',
      imageId: data['imageId'] ?? '',
      joinedAt: DateTime.tryParse(data['createdAt'] ?? '') ?? DateTime.now(),
      score: data['score'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      totalAnswers: data['totalAnswers'] ?? 0,
      isReady: data['isReady'] ?? false,
      isSubmit: data['isSubmit'] ?? false,
    );
  }

  static String toHistoryJson(PartyMember m) => jsonEncode({
        'userId': m.userId,
        'username': m.username,
        'imageId': m.imageId,
        'score': m.score,
        'correctAnswers': m.correctAnswers,
        'totalAnswers': m.totalAnswers,
        'isReady': m.isReady,
        'joinedAt': m.joinedAt.toUtc().toIso8601String(),
        'isSubmit': m.isSubmit,
      });
}

abstract final class PartyQuizQuestionModel {
  static PartyQuizQuestion fromMap(Map<String, dynamic> data) {
    return PartyQuizQuestion(
      question: data['question'],
      options: data['options'] as List<dynamic>? ?? const [],
      category: data['category'] ?? '',
    );
  }
}

ChangeType changeTypeOf(RealtimeChangeType type) => switch (type) {
      RealtimeChangeType.create => ChangeType.create,
      RealtimeChangeType.update => ChangeType.update,
      RealtimeChangeType.delete => ChangeType.delete,
    };
