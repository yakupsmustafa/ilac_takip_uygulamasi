import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Uygulama `--dart-define=USE_EMULATOR=true` ile çalıştırılırsa
/// gerçek Firebase yerine bilgisayardaki Firebase Emulator kullanılır.
///
/// ```bash
/// firebase emulators:start
/// flutter run -d chrome --dart-define=USE_EMULATOR=true
/// ```
class FirebaseEnv {
  FirebaseEnv._();

  static const bool useEmulator = bool.fromEnvironment('USE_EMULATOR');
  static const String emulatorHost =
      String.fromEnvironment('EMULATOR_HOST', defaultValue: 'localhost');
  static const int firestorePort = 8080;
  static const int authPort = 9099;

  static bool _connected = false;

  /// `Firebase.initializeApp` sonrasında bir kez çağrılır.
  static Future<void> connectToEmulatorsIfRequested() async {
    if (!useEmulator || _connected) return;
    // USB ile adb reverse kullanırken 127.0.0.1 telefonun kendisi olmalı.
    const mapHost = emulatorHost == 'localhost';
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, authPort,
        automaticHostMapping: mapHost);
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, firestorePort,
        automaticHostMapping: mapHost);
    _connected = true;
    debugPrint('Firebase Emulator kullanılıyor ($emulatorHost)');
  }
}
