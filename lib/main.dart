import 'dart:ui';
import 'package:flutter/material.dart';
import 'family_panel_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // yakup başkan hikmet baba Firebase ayarlarını eklediğinde aşağıdaki satırı aktif edecek saygilarla:
  // await Firebase.initializeApp();
  runApp(const IlacTakipApp());
}

class IlacTakipApp extends StatelessWidget {
  const IlacTakipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'İlaç Takip Sistemi',
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2C5E58),
      ),
      home: const FamilyPanelScreen(),
    );
  }
}