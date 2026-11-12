import 'package:material_ui/material_ui.dart';

import 'features/drug_match/debug/scan_test_page.dart';

// GEÇİCİ: Şimdilik sadece Joud'un eşleştirme/sesli okuma test sayfası açılıyor.
// Asıl yaşlı arayüzü (Hikmet) hazır olunca burası değişecek.
void main() {
  runApp(const IlacTakipApp());
}

class IlacTakipApp extends StatelessWidget {
  const IlacTakipApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Akıllı İlaç Takip',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.teal)),
      home: const ScanTestPage(),
    );
  }
}
