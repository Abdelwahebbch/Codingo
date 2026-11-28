import 'dart:convert';

import 'package:pfe_test/core/network/appwrite_database.dart';
import 'package:pfe_test/features/party/domain/entities/entity_change.dart';
import 'package:pfe_test/features/party/domain/entities/party.dart';
import 'package:pfe_test/features/party/domain/entities/party_quiz_question.dart';

abstract final class PartyModel {
  static Party fromMap(
    Map<String, dynamic> data, {
    required String id,
    List<PartyMember>? members,
  }) {
    return Party(
      partyId: id,
      partyCode: data['partyCode'],
      partyName: data['partyName'],
      hostId: data['hostId'],
      hostName: data['hostName'],
      members: members,
      maxMembers: data['maxMembers'] ?? 4,
      difficulty: data['difficulty'] ?? 'Normal',
      gameMode: data['gameMode'] ?? 'Classic',
      totalRounds: data['totalRounds'] ?? 5,
      isStarted: data['isStarted'] ?? false,
      isPublic: data['isPublic'] ?? false,
      nbMembers: data['memberCount'] ?? 1,
    );
  }

  static Map<String, dynamic> toCreateMap(Party party) => {
        'partyCode': party.partyCode,
        'partyName': party.partyName,
        'hostId': party.hostId,
        'hostName': party.hostName,
        'maxMembers': party.maxMembers,
        'difficulty': party.difficulty,
        'gameMode': party.gameMode,
        'totalRounds': party.totalRounds,
        'isStarted': party.isStarted,
        'isPublic': party.isPublic,
      };
}

abstract final class PartyMemberModel {
  static PartyMember fromMap(Map<String, dynamic> data) {
    return PartyMember(
      userId: data['userId'],
      username: data['username'] ?? '',
      imageId: data['imageId'] ?? '',
      joinedAt: DateTime.tryParse(data['joinedAt'] ?? '') ?? DateTime.now(),
      score: data['score'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      totalAnswers: data['totalAnswers'] ?? 0,
      isReady: data['isReady'] ?? false,
      isSubmit: data['isSubmit'] ?? false,
    );
  }

  static Map<String, dynamic> toCreateMap(
    String partyId,
    PartyMember member, {
    required bool includeSubmitFlag,
  }) =>
      {
        'partyId': partyId,
        'userId': member.userId,
        'username': member.username,
        'imageId': member.imageId,
        'joinedAt': member.joinedAt.toIso8601String(),
        'score': member.score,
        'correctAnswers': member.correctAnswers,
        'totalAnswers': member.totalAnswers,
        'isReady': member.isReady,
        if (includeSubmitFlag) 'isSubmit': member.isSubmit,
      };

  static String toHistoryJson(PartyMember m) => jsonEncode({
        'userId': m.userId,
        'username': m.username,
        'imageId': m.imageId,
        'score': m.score,
        'correctAnswers': m.correctAnswers,
        'totalAnswers': m.totalAnswers,
        'isReady': m.isReady,
        'joinedAt': m.joinedAt.toIso8601String(),
        'isSubmit': m.isSubmit,
      });
}

abstract final class PartyQuizQuestionModel {
  static PartyQuizQuestion fromMap(Map<String, dynamic> data) {
    return PartyQuizQuestion(
      question: data['question'],
      options: data['options'] as List<dynamic>? ?? const [],
      // Stored as a number or a numeric string depending on the generator.
      correct: data['correct'] is int
          ? data['correct']
          : int.tryParse('${data['correct']}') ?? -1,
      category: data['category'] ?? '',
    );
  }
}

ChangeType changeTypeOf(RealtimeChangeType type) => switch (type) {
      RealtimeChangeType.create => ChangeType.create,
      RealtimeChangeType.update => ChangeType.update,
      RealtimeChangeType.delete => ChangeType.delete,
      RealtimeChangeType.unknown => ChangeType.unknown,
    };
