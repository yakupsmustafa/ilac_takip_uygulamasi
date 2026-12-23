import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:its/modules/hikmet/screens/home/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:its/ocr/ocr_client.dart';
import 'package:its/ocr/brand_evidence.dart';
import 'package:its/ocr/scan_review.dart';
import 'package:its/modules/hikmet/core/services/notification_service.dart';
import 'package:its/modules/hikmet/models/medication_reminder.dart';

void main() {
  test('Android hatırlatıcısı özel alarm sesi ve titreşim kullanır', () {
    final alarm = NotificationService.alarmDetails.android!;
    expect(alarm.audioAttributesUsage, AudioAttributesUsage.alarm);
    expect(alarm.sound, isA<RawResourceAndroidNotificationSound>());
    expect(alarm.playSound && alarm.enableVibration, isTrue);
    expect(alarm.vibrationPattern!.length, greaterThan(2));
    expect(alarm.fullScreenIntent, isTrue);
  });

  testWidgets('İlaç saati uyarısı zamanında açılır ve ekranda kalır', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: DoseAlert(
            time: '10:00',
            dueIn: Duration(seconds: 5),
          ),
        ),
      ),
    );
    expect(find.textContaining('İlaç saati'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('10:00'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining('İlaçlarımı göster'), findsOneWidget);
  });
  test('Ayrı marka eki, açıklama ve yanıltıcı alt adaylar', () {
    expect(
      brandEvidence('Theraflu\n650 mg\nTablet\nForte'),
      contains('theraflu forte'),
    );
    expect(brandEvidence('Gripal\nEnfeksiyonların'), isNot(contains('gripal')));
    expect(brandEvidence('Gripal\n25 mg'), contains('gripal'));
    expect(showBrandScore(0.83, 1.0), isFalse);
    expect(showBrandScore(0.88, 0.88), isTrue);
    expect(showBrandScore(0.79, 0.79), isFalse);
  });
  test('yalnız etiketli geçerli tarih adayı forma sunulur', () {
    OcrResult parse(String source, String? date) => OcrResult.fromJson({
      'ham_metin': ' Parol ',
      'ilac_adi': 'YANLIŞ',
      'son_kullanma_tarihi': date,
      'tarih_kaynagi': source,
    });
    expect(parse('genel', '2027-09').expiry, isNull);
    expect(parse('anahtar', '2027-13').expiry, isNull);
    expect(parse('anahtar', null).expiry, isNull);
    expect(parse('anahtar', '2025-07').expiry, '07/2025');
    expect(parse('anahtar', '2025-07').text, 'Parol');
  });

  test('yalnız gelecekteki bekleyen doz için bildirim kurulur', () {
    final now = DateTime(2026, 12, 13, 12);
    const med = MedicationReminder(
      id: '1',
      name: 'Deneme',
      dosage: '',
      hour: 14,
      minute: 0,
    );
    expect(NotificationService.shouldSchedule(med, now), isTrue);
    expect(
      NotificationService.shouldSchedule(med.copyWith(hour: 10), now),
      isFalse,
    );
    for (final status in ['skipped', 'taken', 'missed']) {
      expect(
        NotificationService.shouldSchedule(
          med.copyWith(doseStatus: status),
          now,
        ),
        isFalse,
      );
    }
    expect(
      NotificationService.shouldSchedule(
        med.copyWith(expiryDate: DateTime(2000)),
        now,
      ),
      isFalse,
    );
  });

  for (final selectName in [true, false]) {
    testWidgets('ad ve SKT ayrı onaylanır, ad seçimi $selectName', (
      tester,
    ) async {
      ScanSelection? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<ScanSelection>(
                    context: context,
                    builder: (_) => const ScanReview(
                      result: OcrResult('PAROL', '07/2025'),
                      names: ['PAROL'],
                    ),
                  );
                },
                child: const Text('Tara'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Tara'));
      await tester.pumpAndSettle();
      expect(find.text('Bu tarih geçmiş.'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text(selectName ? 'PAROL' : 'SKT adayı: 07/2025'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seçtiklerimi forma aktar'));
      await tester.pumpAndSettle();
      expect(result?.name, selectName ? 'PAROL' : null);
      expect(result?.expiry, selectName ? null : '07/2025');
    });
  }
}
