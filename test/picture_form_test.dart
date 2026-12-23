import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
// Test doubles use the interface implemented by the registered image picker.
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:its/modules/hikmet/screens/magnifier/magnifier_screen.dart';
import 'package:its/add_medication_screen.dart';
import 'package:its/ocr/ocr_client.dart';
import 'package:its/modules/joud/core/models/drug.dart';
import 'package:its/modules/joud/core/models/drug_match.dart';
import 'package:its/data/models/medication.dart';

class _Picker extends ImagePickerPlatform {
  final calls = <ImageSource>[];
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    calls.add(source);
    if (source == ImageSource.camera) return null;
    return XFile.fromData(
      img.encodePng(img.Image(width: 80, height: 60)),
      mimeType: 'image/png',
      name: 'sample.png',
    );
  }
}

void main() {
  DrugMatch match(String brand, [double score = 1]) => DrugMatch(
    drug: Drug(id: 1, barcode: '', name: '$brand 25 mg', brand: brand,
        activeIngredient: '', atcCode: '', company: '', suspended: false),
    score: score, source: MatchSource.text, matchedText: brand,
  );
  test('Sadece kutuda açıkça bulunan tek marka okunur', () {
    final a = match('ARVELES');
    expect(spokenBrand('Arveles 25 mg SKT 09/2027', [a]), 'ARVELES');
    expect(spokenBrand('ARVELES PAROL', [a, match('PAROL')]), isNull);
    expect(spokenBrand('ARVEL', [a]), isNull);
    expect(spokenBrand('ARVELES', [match('ARVELES', 0.6)]), isNull);
    expect(spokenBrand('', []), isNull);
  });
  test('Kişisel ad tek ve etkin karta aittir, diğer durumda marka okunur', () {
    const a = Medication(id: 'a', customName: 'Vitamin D hapım',
        officialName: 'ÖRNEK');
    const b = Medication(id: 'b', customName: 'Diğer', officialName: 'Örnek');
    const c = Medication(id: 'c', customName: 'Eski', officialName: 'Örnek',
        active: false);
    const d = Medication(id: 'd', customName: 'Sabah hapım',
        officialName: 'ÖRNEK 25 mg tablet');
    expect(readingName('ÖRNEK', 'Örnek', [a, c]), 'Vitamin D hapım');
    expect(readingName('ÖRNEK', 'Örnek', [a, b]), 'Örnek');
    expect(readingName('ÖRNEK', 'Örnek', [c]), 'Örnek');
    expect(readingName('ÖRNEK', 'Örnek 50 mg', [d]), 'Örnek');
    expect(readingName('ÖRNEK', 'Örnek 25 mg', [d]), 'Sabah hapım');
    expect(readingName('ARVELES', 'ARVELES', [a]), 'Arveles');
  });
  for (final magnifier in [true, false]) {
    testWidgets(
      magnifier
          ? 'Kamera iptal edilir, galeriden seçilen marka bir kez seslendirilir'
          : 'Aile formu fotoğraf ve üç aşama',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final original = ImagePickerPlatform.instance;
        final fake = _Picker();
        final spoken = <String>[];
        var scans = 0;
        ImagePickerPlatform.instance = fake;
        addTearDown(() => ImagePickerPlatform.instance = original);
        await tester.pumpWidget(
          MaterialApp(
            home: magnifier
                ? MagnifierScreen(
                    readBrand: (_, _) async => ++scans == 1
                        ? readingName('ARVELES', 'ARVELES', [])
                        : null,
                    speak: (brand) async => spoken.add(brand),
                  )
                : const AddMedicationScreen(familyId: 'demo'),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> press(String text) async {
          final f = find.text(text);
          await Scrollable.ensureVisible(tester.element(f), alignment: 0.80);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        await press(magnifier ? 'İlacın fotoğrafını çek' : 'Kamerayla Çek');
        expect(spoken, isEmpty);
        expect(find.text('Tekrar dinle'), findsNothing);
        expect(find.byType(Image), findsNothing);
        await press(magnifier ? 'Galeriden seç' : 'Galeriden Seç');
        expect(fake.calls, [ImageSource.camera, ImageSource.gallery]);
        if (magnifier) {
          expect(spoken, ['Arveles']);
          await press('Tekrar dinle');
          await press('Tekrar dinle');
          expect(spoken, ['Arveles', 'Arveles', 'Arveles']);
          expect(scans, 1);
          await press('Galeriden seç');
          expect(find.text('Tekrar dinle'), findsNothing);
          expect(spoken.length, 3);
          expect(find.text('ARVELES'), findsNothing);
          expect(find.byType(Image), findsNothing);
          expect(find.byType(InteractiveViewer), findsNothing);
        } else {
          expect(find.byType(Image), findsOneWidget);
          expect(
            OcrClient.base.isEmpty
                ? find.textContaining('Tarama servisi ayarlanmamış')
                : find.text('Kutuyu tara'),
            findsOneWidget,
          );
          await tester.ensureVisible(find.byIcon(Icons.delete_outline));
          await tester.tap(find.byIcon(Icons.delete_outline));
          await tester.pumpAndSettle();
          expect(find.text('Kutuyu tara'), findsNothing);
          await press('Sonraki Aşamaya Geç');
          await tester.enterText(find.byType(TextField).first, 'Deneme');
          await tester.enterText(find.byType(TextField).at(1), 'Deneme Ürünü');
          await press('Tarih seçin (Örn: 12/2027)');
          await press('ONAYLA');
          await press('Sonraki Aşamaya Geç');
          await press('İlacı Kaydet');
          expect(find.textContaining('en az bir saat'), findsOneWidget);
          await press('Hatırlatıcı Ekle');
          await press('Önceki Adım');
          expect(
            tester
                .widget<TextField>(find.byType(TextField).first)
                .controller!
                .text,
            'Deneme',
          );
        }
      },
    );
  }
}
