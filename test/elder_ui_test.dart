import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its/modules/hikmet/app.dart';
import 'package:its/modules/hikmet/widgets/accessible_card.dart';
import 'package:its/modules/hikmet/core/services/storage_service.dart';
import 'package:its/modules/hikmet/providers/firebase_daily_doses_provider.dart';
import 'package:its/modules/hikmet/providers/firebase_health_records_provider.dart';
import 'package:its/modules/hikmet/providers/firebase_emergency_contacts_provider.dart';
import 'package:its/modules/hikmet/providers/firebase_add_health_record_provider.dart';
import 'package:its/modules/hikmet/providers/settings_provider.dart';
import 'package:its/modules/hikmet/models/app_settings.dart';
import 'package:its/modules/hikmet/models/emergency_contact.dart';
import 'package:its/data/models/models.dart' as data;
import 'package:its/data/repositories/intake_repository.dart';
import 'package:its/modules/hikmet/providers/elder_session_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });
  testWidgets('Ana menüde beş seçenek ve tek bir boş plan mesajı var', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          elderNameProvider.overrideWith((_) => Stream.value('Ayşe Teyze')),
          firebaseDailyDosesProvider.overrideWith((_) => Stream.value([])),
          firebaseHealthRecordsProvider.overrideWith((_) => Stream.value([])),
        ],
        child: const MaterialApp(home: HikmetApp()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('İlaç Dostum'), findsOneWidget);
    expect(find.text('Ayşe Teyze'), findsOneWidget);
    expect(tester.getCenter(find.text('Ayşe Teyze')).dy,
        greaterThan(tester.getCenter(find.text('İlaç Dostum')).dy));
    expect(find.textContaining('Hikmet'), findsNothing);
    expect(find.textContaining('planlanmış ilaç'), findsOneWidget);
    expect(find.text('Yazı Boyutu ve Görünüm'), findsOneWidget);
    expect(find.byType(AccessibleCard), findsNWidgets(5));
    await tester.ensureVisible(find.text('Çıkış yap'));
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Evet, çıkış yap'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('İlaç Dostum'), findsOneWidget);
  });
  for (final page in [
    'Yazı Boyutu ve Görünüm',
    'İlaç Adını Dinle',
    'Sağlık Takibim',
    'İlaçlarım',
    'Acil Durum',
  ]) {
    testWidgets('Dar ekranda $page', (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      int writes = 0;
      await StorageService().saveSettings(
        const AppSettings(fontSizeLevel: FontSizeLevel.huge),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseDailyDosesProvider.overrideWith(
              (_) => Stream.value([
                DoseItem(
                  medication: const data.Medication(
                    id: 'm',
                    customName: 'Deneme kutusu',
                    note: 'Deneme notu',
                    expiryMonth: '2032-10',
                  ),
                  schedule: const data.MedicationSchedule(
                    id: 's',
                    medicationId: 'm',
                    time: '23:25',
                    timeSlot: data.TimeSlot.gece,
                    startDate: '2025-01-01',
                  ),
                  scheduledAt: DateTime.now(),
                  status: data.DoseStatus.pending,
                ),
              ]),
            ),
            firebaseHealthRecordsProvider.overrideWith(
              (_) => Stream.value([
                data.HealthRecord(
                  id: 'h',
                  measuredAt: DateTime.now(),
                  recordedBy: 'demo',
                  systolic: 120,
                  diastolic: 80,
                  pulse: 70,
                  bloodSugar: 100,
                ),
              ]),
            ),
            firebaseEmergencyContactsProvider.overrideWith(
              (_) => Stream.value([
                const EmergencyContact(
                  id: 'c',
                  name: 'Uzun İsimli Deneme Kişisi',
                  relationship: 'Yakın',
                  phoneNumber: '0000000000',
                  isPrimary: true,
                ),
              ]),
            ),
            firebaseAddHealthRecordProvider.overrideWithValue((record) async {
              expect(record.systolic, 125);
              writes++;
            }),
          ],
          child: const MaterialApp(home: HikmetApp()),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> press(String text) async {
        final target = find.text(text);
        await tester.scrollUntilVisible(
          target,
          220,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byIcon(Icons.contrast));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.light_mode), findsOneWidget);
      expect(StorageService().loadSettings().isHighContrast, isTrue);
      await press(page);
      final ctx = tester.element(find.byType(Scaffold).last);
      expect(Theme.of(ctx).brightness, Brightness.dark);
      expect(MediaQuery.textScalerOf(ctx).scale(10), 16);
      if (page.startsWith('Yazı')) {
        await press('Çok Büyük');
        expect(MediaQuery.textScalerOf(ctx).scale(10), 13.5);
        await tester.scrollUntilVisible(
          find.byType(Switch),
          180,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(Theme.of(ctx).brightness, Brightness.light);
        expect(
          ProviderScope.containerOf(ctx).read(settingsProvider).isHighContrast,
          isFalse,
        );
      } else if (page == 'İlaç Adını Dinle') {
        expect(find.text('Galeriden seç'), findsOneWidget);
        expect(find.text('İlacın fotoğrafını çek'), findsOneWidget);
        expect(find.byType(FilledButton), findsNWidgets(2));
        expect(find.byType(InteractiveViewer), findsNothing);
      } else if (page.startsWith('Sağlık')) {
        await tester.scrollUntilVisible(
          find.text('Büyük Tansiyon (Systolic)'),
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_circle).first);
        await tester.pumpAndSettle();
        await press('BU ÖLÇÜMÜ KAYDET');
        await tester.tap(find.text('İPTAL'));
        await tester.pumpAndSettle();
        expect(writes, 0);
        await press('BU ÖLÇÜMÜ KAYDET');
        await tester.tap(find.text('ONAYLA'));
        await tester.pumpAndSettle();
        expect(writes, 1);
      } else if (page.startsWith('İlaçlarım')) {
        await tester.scrollUntilVisible(
          find.text('Not: Deneme notu'),
          160,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Belirtilmedi'), findsNothing);
        expect(find.textContaining('Deneme notu'), findsOneWidget);
        await press('YENİ İLAÇ HATIRLATICISI EKLE');
        expect(find.byType(TextField), findsWidgets);
        Navigator.of(tester.element(find.byType(TextField).first)).pop();
        await tester.pumpAndSettle();
      } else {
        await press('112 ACİL SERVİSİ ARA');
        await tester.tap(find.text('İPTAL'));
        await tester.pumpAndSettle();
        await press('YENİ ACİL KİŞİ EKLE');
        expect(find.byType(TextField), findsWidgets);
        Navigator.of(tester.element(find.byType(TextField).first)).pop();
        await tester.pumpAndSettle();
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('İlaç Dostum'), findsOneWidget);
    });
  }
}
