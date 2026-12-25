import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';
import 'package:pfe_test/core/network/cloud_functions_client.dart';
import 'package:pfe_test/core/services/notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gives the backend this phone's FCM token, so it can send notifications.
///
/// Failures are only logged: the app works the same without notifications.
class PushNotificationsService implements Notifications {
  PushNotificationsService(this._functions,
      {Future<SharedPreferences> Function()? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance;

  final CloudFunctionsClient _functions;
  final Future<SharedPreferences> Function() _preferences;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Turned off by the player in the settings.
  static const _off = 'codingo.notifications.off';

  /// The server may know this phone's token.
  static const _registered = 'codingo.notifications.registered';

  static bool _allows(NotificationSettings settings) =>
      settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional;

  Future<void> _register(bool enabled) async {
    // register() would give an id of another kind, which the backend cannot
    // send to yet.
    // ignore: deprecated_member_use
    final token = await _messaging.getToken();
    if (token == null) return;
    final prefs = await _preferences();
    if (enabled) await prefs.setBool(_registered, true);
    await _functions.call(
        CloudFunctions.registerDevice, {'token': token, 'enabled': enabled});
    if (!enabled) await prefs.remove(_registered);
  }

  @override
  Future<bool> areOn() async {
    if ((await _preferences()).getBool(_off) ?? false) return false;
    return _allows(await _messaging.getNotificationSettings());
  }

  @override
  Future<bool> turnOn() async {
    if (!_allows(await _messaging.requestPermission())) return false;
    await (await _preferences()).remove(_off);
    await _register(true);
    return true;
  }

  @override
  Future<void> turnOff() async {
    // First, so refresh() can finish the work when this fails offline.
    await (await _preferences()).setBool(_off, true);
    await _register(false);
  }

  @override
  Future<void> refresh() async {
    try {
      final isRegistered = (await _preferences()).getBool(_registered) ?? false;
      final isOn = await areOn();
      if (isOn || isRegistered) await _register(isOn);
    } catch (e) {
      debugPrint('PushNotificationsService - refresh failed: $e');
    }
  }

  @override
  Future<void> forgetPhone() async {
    try {
      final prefs = await _preferences();
      if (!(prefs.getBool(_registered) ?? false)) return;
      // A deleted token gets no messages, and the server then forgets it.
      // ignore: deprecated_member_use
      await _messaging.deleteToken();
      await prefs.remove(_registered);
    } catch (e) {
      debugPrint('PushNotificationsService - forgetPhone failed: $e');
    }
  }

  @override
  Stream<String> get openedClasses async* {
    final first = await _messaging.getInitialMessage();
    if (first?.data['classId'] case final String id) yield id;
    yield* FirebaseMessaging.onMessageOpenedApp
        .where((message) => message.data['classId'] is String)
        .map((message) => message.data['classId'] as String);
  }
}
