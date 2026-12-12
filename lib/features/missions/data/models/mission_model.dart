import 'dart:convert';

import 'package:pfe_test/core/network/firestore_database.dart';
import 'package:pfe_test/features/missions/domain/entities/chat_message.dart';
import 'package:pfe_test/features/missions/domain/entities/mission.dart';

/// Maps mission rows to [Mission] entities.
abstract final class MissionModel {
  static Mission fromRow(DbRow row) => fromMap(row.data, id: row.id);

  /// Each mission type keeps only the fields it uses: for example code
  /// missions never load the stored `solution` (that column holds the
  /// learner's own submitted code once solved).
  static Mission fromMap(Map<String, dynamic> data, {required String id}) {
    final type = MissionType.values
        .firstWhere((e) => e.name.contains(data['type'] as String));
    final hasInitialCode = type == MissionType.complete ||
        type == MissionType.debug ||
        type == MissionType.test;
    final hasSolution = type == MissionType.test ||
        type == MissionType.singleChoice ||
        type == MissionType.multipleChoice;
    final hasOptions = type == MissionType.singleChoice ||
        type == MissionType.multipleChoice ||
        type == MissionType.ordering;

    return Mission(
      id: id,
      title: data['title'],
      description: data['description'],
      type: type,
      points: data['points'],
      difficulty: data['difficulty'],
      nbFailed: data['nbFailed'],
      aiPointsUsed: data['aiPointsUsed'],
      isCompleted: data['isCompleted'],
      conversation: List<String>.from(data['conversation'] ?? [])
          .map(decodeMessage)
          .toList(),
      initialCode: hasInitialCode ? data['initialCode'] : null,
      solution: hasSolution ? data['solution'] : null,
      options: hasOptions
          ? (type == MissionType.singleChoice
              ? (data['options'] ?? [])
              : data['options'])
          : null,
      correctOrder: type == MissionType.ordering ? data['correctOrder'] : null,
      isSurrendered: data['Surrendered'] ?? false,
      conceptId: data['conceptId'],
    );
  }

  /// Conversation entries are stored as JSON `{role, message}` strings.
  static ChatMessage decodeMessage(String encoded) {
    final json = jsonDecode(encoded) as Map<String, dynamic>;
    return ChatMessage(role: json['role'], message: json['message']);
  }

  static String encodeMessage(ChatMessage m) =>
      jsonEncode({'role': m.role, 'message': m.message});
}
