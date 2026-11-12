import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_takip/main.dart';

void main() {
  testWidgets('Test sayfası açılıyor', (tester) async {
    await tester.pumpWidget(const IlacTakipApp());
    expect(find.text('Eşleştirme ve Sesli Okuma Testi'), findsOneWidget);
    expect(find.text('Eşleştir ve Oku'), findsOneWidget);
  });
}
