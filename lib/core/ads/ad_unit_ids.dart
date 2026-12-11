import 'package:flutter/foundation.dart';

/// AdMob ad unit IDs, read at compile time from `.env`.
///
/// Pass the file on every run/build (the VS Code launch configs already do):
///   flutter run --dart-define-from-file=.env
///   flutter build appbundle --dart-define-from-file=.env
///
/// Debug builds always use Google's official test units. Release builds use
/// the values from `.env`, and fall back to the test units when a value is
/// missing, so a build without the file still works (it just shows test ads).
///
/// The AdMob *App ID* (`ADMOB_APP_ID`) goes to AndroidManifest.xml through
/// android/app/build.gradle.kts, which reads the same `.env`.
class AdUnitIds {
  AdUnitIds._();

  static const _envBanner = String.fromEnvironment('ADMOB_BANNER_ID');
  static const _envInterstitial =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ID');

  // Google test ad units for Android, safe to load during development.
  static const _testBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  static String get banner => _pick(_envBanner, _testBanner);
  static String get interstitial => _pick(_envInterstitial, _testInterstitial);

  static String _pick(String fromEnv, String test) =>
      kReleaseMode && fromEnv.isNotEmpty ? fromEnv : test;
}
