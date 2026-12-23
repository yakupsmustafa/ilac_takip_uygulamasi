
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'data/services/firebase_env.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';

import 'family_panel_screen.dart';
import 'modules/hikmet/app.dart';
import 'modules/hikmet/providers/elder_session_provider.dart';
import 'data/services/auth_service.dart';
import 'data/services/family_service.dart';
import 'screens/auth/family_home_screen.dart';
import 'modules/hikmet/core/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: FirebaseEnv.useEmulator
        ? DefaultFirebaseOptions.currentPlatform.copyWith(
            projectId: 'demo-ilac-takip',
            // Web oturumları API anahtarına göre saklanır. Demo profillerini
            // aynı kaynaktaki üretim oturumlarından ayrı tut.
            apiKey: kIsWeb ? 'demo-ilac-takip' : null,
            authDomain: kIsWeb ? 'demo-ilac-takip.firebaseapp.com' : null,
          )
        : DefaultFirebaseOptions.currentPlatform,
  );

  await FirebaseEnv.connectToEmulatorsIfRequested();
  await StorageService().initialize();

  runApp(
    const ProviderScope(
      child: IlacTakipApp(),
    ),
  );
}

class IlacTakipApp extends StatelessWidget {
  const IlacTakipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İlaç Takip Sistemi',
      // Firebase Auth places its emulator warning over the bottom of the page.
      builder: kIsWeb && FirebaseEnv.useEmulator
          ? (context, child) => Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.sizeOf(context).width < 540 ? 64 : 36),
                child: child,
              )
          : null,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2C5E58),
      ),
      home: AuthGate(
        familyHome: (context, user) {
          return FamilyHomeScreen(
            user: user,
            authService: AuthService(),
            familyService: FamilyService(),
            onOpenFamily: (family) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FamilyPanelScreen(
                    familyId: family.id,
                  ),
                ),
              );
            },
          );
        },
        elderHome: (context, user, familyId) {
          return ProviderScope(
            key: ValueKey('${user.uid}:$familyId'),
            overrides: [
              elderFamilyIdProvider.overrideWithValue(familyId),
              elderUidProvider.overrideWithValue(user.uid),
              elderNameProvider.overrideWith((_) => FamilyService()
                  .watchFamily(familyId)
                  .map((family) => family?.elderName.trim() ?? '')
                  .distinct()),
            ],
            child: const HikmetApp(),
          );
        },
      ),
    );
  }
}
