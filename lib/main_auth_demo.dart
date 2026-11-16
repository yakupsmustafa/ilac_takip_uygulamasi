import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'data/services/firebase_env.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';

/// Giriş, aile ve davet kodu akışını denemek için ayrı giriş noktası.
/// Yaman'ın `main.dart` dosyasına dokunmadan çalışır.
///
/// Gerçek Firebase ile:
///   flutter run -d chrome -t lib/main_auth_demo.dart
///
/// Bilgisayardaki Emulator ile (önerilen, gerçek veriye dokunmaz):
///   firebase emulators:start
///   flutter run -d chrome -t lib/main_auth_demo.dart --dart-define=USE_EMULATOR=true
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseEnv.connectToEmulatorsIfRequested();
  runApp(const AuthDemoApp());
}

class AuthDemoApp extends StatelessWidget {
  const AuthDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İlaç Takip – Giriş',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2C5E58),
      ),
      home: AuthGate(),
    );
  }
}
