import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/core/network/firestore_database.dart';

/// Saves this device's FCM token so the backend can send it notifications.
class PushNotificationsService {
  PushNotificationsService(this._db);

  final FirestoreDatabase _db;

  Future<void> registerNotificationDevice(String userId) async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await _db.createRow(
        tableId: Tables.userDevices,
        rowId: token,
        data: {'userId': userId},
      );
    } on ConflictFailure {
      // Already registered.
    } catch (e) {
      debugPrint('PushNotificationsService: failed to register device: $e');
    }
  }
}
