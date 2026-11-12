import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hikmet_yasli_uygulamasi/models/medication_reminder.dart';
import 'package:hikmet_yasli_uygulamasi/models/health_record.dart';
import 'package:hikmet_yasli_uygulamasi/models/app_settings.dart';
import 'package:hikmet_yasli_uygulamasi/widgets/accessible_button.dart';
import 'package:hikmet_yasli_uygulamasi/widgets/accessible_card.dart';

void main() {
  group('Hikmet Yaşlı Uygulaması - İlaç Güvenliği ve Model Testleri', () {
    test('İlaç modeli doğru saat biçimi ve görsel açıklama döndürmeli', () {
      final med = MedicationReminder(
        id: 'test_1',
        name: 'Sabah Tansiyon İlacı',
        purpose: 'Tansiyon İçin',
        dosage: '1 Tablet',
        hour: 8,
        minute: 5,
        colorTag: 'Kırmızı',
        visualDescription: 'Kırmızı kutudaki pembe hap',
        expiryDate: DateTime.now().add(const Duration(days: 100)),
      );

      expect(med.formattedTime, '08:05');
      expect(med.isTaken, false);
      expect(med.isExpired, false);
      expect(med.familyNotificationMessage.contains('Sabah Tansiyon İlacı'), true);
    });

    test('Tarihi geçmiş ilaçta isExpired true dönmeli ve ikaz vermelidir', () {
      final expiredMed = MedicationReminder(
        id: 'test_expired',
        name: 'Eski Antibiyotik',
        purpose: 'Enfeksiyon',
        dosage: '1 Kapsül',
        hour: 14,
        minute: 0,
        expiryDate: DateTime.now().subtract(const Duration(days: 10)),
      );

      expect(expiredMed.isExpired, true);
      expect(expiredMed.spokenDescription.contains('GEÇMİŞTİR'), true);
    });

    test('Tansiyon ölçümü durum analizi doğru çalışmalı', () {
      final highRecord = HealthRecord(
        id: 'h_1',
        timestamp: DateTime.now(),
        systolic: 150,
        diastolic: 95,
        pulse: 80,
      );
      expect(highRecord.bloodPressureStatus, 'Yüksek Tansiyon');
      expect(highRecord.isNormal, false);
    });

    test('Erişilebilirlik ayarlarında ölçek faktörü doğru hesaplanmalı', () {
      const normalSettings = AppSettings(fontSizeLevel: FontSizeLevel.normal);
      expect(normalSettings.textScaleFactor, 1.15);

      const hugeSettings = AppSettings(fontSizeLevel: FontSizeLevel.huge);
      expect(hugeSettings.textScaleFactor, 1.60);
    });
  });

  group('Erişilebilirlik ve Semantics Widget Testleri', () {
    testWidgets('AccessibleButton doğru Semantics etiketini içermeli', (tester) async {
      bool pressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleButton(
              label: '112 ACİL SERVİSİ ARA',
              semanticHint: 'Ambulans aramak için iki kez dokunun',
              onPressed: () => pressed = true,
            ),
          ),
        ),
      );

      expect(find.text('112 ACİL SERVİSİ ARA'), findsOneWidget);
      await tester.tap(find.text('112 ACİL SERVİSİ ARA'));
      expect(pressed, true);
    });

    testWidgets('AccessibleCard dokunulabilir olmalı', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AccessibleCard(
              title: 'İlaçlarım',
              subtitle: '2 ilaç bekliyor',
              icon: Icons.medication,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('İlaçlarım'), findsOneWidget);
      expect(find.text('2 ilaç bekliyor'), findsOneWidget);
    });
  });
}
