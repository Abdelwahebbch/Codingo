import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:pfe_test/core/constants/backend_constants.dart';

/// Set to use the local Firebase emulators in debug builds, for example
/// `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` on an Android emulator.
const _emulatorHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

/// Connects to Firebase. Call once, before anything uses the backend.
/// The project comes from `android/app/google-services.json`.
Future<void> initFirebase() async {
  await Firebase.initializeApp();

  // CacheManager is the app's offline cache; a second one underneath would
  // hide from it whether data really came from the network.
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: false);

  if (kDebugMode && _emulatorHost.isNotEmpty) {
    await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
    await FirebaseStorage.instance.useStorageEmulator(_emulatorHost, 9199);
    FirebaseFunctions.instanceFor(region: CloudFunctions.region)
        .useFunctionsEmulator(_emulatorHost, 5001);
  }
}
