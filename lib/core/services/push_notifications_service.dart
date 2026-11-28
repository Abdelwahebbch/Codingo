import 'package:appwrite/appwrite.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/constants/appwrite_constants.dart';
import 'package:pfe_test/core/network/appwrite_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers this device's FCM token as an Appwrite push target.
class PushNotificationsService {
  PushNotificationsService({required this.appwriteService});

  static const _tokenKey = 'fcmToken';

  final AppwriteService appwriteService;

  Future<void> registerNotificationDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString(_tokenKey);
    final fcmToken = await FirebaseMessaging.instance.getToken();

    if (fcmToken == null || fcmToken == storedToken) return;
    try {
      await appwriteService.account.createPushTarget(
        targetId: ID.unique(),
        identifier: fcmToken,
        providerId: AppwriteConstants.pushProviderId,
      );
      await prefs.setString(_tokenKey, fcmToken);
    } catch (e) {
      debugPrint('PushNotificationsService: failed to register device: $e');
    }
  }
}
