import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its/data/models/models.dart';
import 'package:its/data/repositories/repositories.dart';
import 'package:its/data/services/service_exception.dart';

const fam = 'fam1';

void main() {
  late FakeFirebaseFirestore db;
  late MedicationsRepository meds;
  late IntakeRepository intake;
  late DateTime now;

  setUp(() {
    db = FakeFirebaseFirestore();
    now = DateTime(2026, 11, 13, 9, 0);
    meds = MedicationsRepository(firestore: db);
    intake = IntakeRepository(firestore: db, clock: () => now);
  });

  Matcher throwsCode(String code) =>
      throwsA(isA<ServiceException>().having((e) => e.code, 'code', code));

  Future<List<Map<String, dynamic>>> schedulesOf(String medId) async =>
      (await db
              .collection('families/$fam/schedules')
              .where('medicationId', isEqualTo: medId)
              .get())
          .docs
          .map((d) => {'id': d.id, ...d.data()})
          .toList();

  group('MedicationsRepository', () {
    test('ekleme: oluşturan, aktiflik ve zaman damgaları yazılır', () async {
      final id = await meds.addMedication(
          fam, const Medication(id: '', customName: 'Tansiyon'),
          uid: 'ahmet');
      final doc = await db.doc('families/$fam/medications/$id').get();
      expect(doc.data()!['createdBy'], 'ahmet');
      expect(doc.data()!['active'], isTrue);
      expect(doc.data()!['createdAt'], isNotNull);
    });

    test('güncelleme oluşturanı ve oluşturma zamanını korur', () async {
      final id = await meds.addMedication(
          fam, const Medication(id: '', customName: 'Tansiyon'),
          uid: 'ahmet');
      final before = (await db.doc('families/$fam/medications/$id').get()).data()!;
      final m = await meds.getMedication(fam, id);
      await meds.updateMedication(
          fam, m!.copyWith(dosage: '2 tablet', createdBy: 'baskasi'));
      final after = (await db.doc('families/$fam/medications/$id').get()).data()!;
      expect(after['dosage'], '2 tablet');
      expect(after['createdBy'], 'ahmet');
      expect(after['createdAt'], before['createdAt']);
    });

    test('liste: pasif ilaçlar gizlenir, ada göre sıralanır', () async {
      await meds.addMedication(fam, const Medication(id: '', customName: 'şeker'), uid: 'u');
      await meds.addMedication(fam, const Medication(id: '', customName: 'Ağrı'), uid: 'u');
      final id = await meds.addMedication(
          fam, const Medication(id: '', customName: 'Mide'), uid: 'u');
      await meds.deactivateMedication(fam, id);

      final list = await meds.watchMedications(fam).first;
      expect(list.map((m) => m.customName), ['Ağrı', 'şeker']);
      final all = await meds.watchMedications(fam, includeInactive: true).first;
      expect(all, hasLength(3));
    });

    test('saveWithTimes: yeni ilaç ve saatleri birlikte oluşur', () async {
      final id = await meds.saveWithTimes(
        fam,
        const Medication(id: '', customName: 'Tansiyon'),
        ['20:00', '08:30', '08:30'], // tekrar eden bir kez sayılır
        uid: 'ahmet',
        startDate: DateTime(2026, 11, 13),
      );
      final s = await schedulesOf(id);
      expect(s.map((e) => e['time']).toList()..sort(), ['08:30', '20:00']);
      expect(s.firstWhere((e) => e['time'] == '08:30')['timeSlot'], 'sabah');
      expect(s.firstWhere((e) => e['time'] == '20:00')['timeSlot'], 'aksam');
      expect(s.every((e) => e['startDate'] == '2026-11-13'), isTrue);
    });

    test('saveWithTimes: saat değişince eski pasifleşir, yenisi eklenir', () async {
      final id = await meds.saveWithTimes(
          fam, const Medication(id: '', customName: 'Tansiyon'), ['08:00', '20:00'],
          uid: 'ahmet');
      final keep = (await schedulesOf(id)).firstWhere((e) => e['time'] == '08:00')['id'];

      final m = await meds.getMedication(fam, id);
      await meds.saveWithTimes(fam, m!, ['08:00', '12:00'], uid: 'ahmet');

      final s = await schedulesOf(id);
      expect(s.firstWhere((e) => e['time'] == '20:00')['active'], isFalse);
      expect(s.firstWhere((e) => e['time'] == '12:00')['active'], isTrue);
      final eight = s.where((e) => e['time'] == '08:00').toList();
      expect(eight, hasLength(1)); // yeniden oluşturulmadı
      expect(eight.first['id'], keep);

      final active = await meds.getSchedulesOf(fam, id);
      expect(active.map((e) => e.time), ['08:00', '12:00']);
    });

    test('saveWithTimes: hatalı veya boş saat listesi reddedilir', () async {
      const m = Medication(id: '', customName: 'X');
      await expectLater(meds.saveWithTimes(fam, m, ['8:00'], uid: 'u'),
          throwsCode('invalid-time'));
      await expectLater(
          meds.saveWithTimes(fam, m, [], uid: 'u'), throwsCode('no-time'));
    });

    test('pasifleştirme ilacı ve saatlerini kapatır', () async {
      final id = await meds.saveWithTimes(
          fam, const Medication(id: '', customName: 'X'), ['08:00', '20:00'],
          uid: 'u');
      await meds.deactivateMedication(fam, id);
      final s = await schedulesOf(id);
      expect(s.every((e) => e['active'] == false), isTrue);
      expect((await meds.getMedication(fam, id))!.active, isFalse);
    });

    test('silme ilacı ve saatlerini siler, geçmiş kalır', () async {
      final id = await meds.saveWithTimes(
          fam, const Medication(id: '', customName: 'Tansiyon'), ['08:00'],
          uid: 'u');
      final med = (await meds.getMedication(fam, id))!;
      final sch = (await meds.getSchedulesOf(fam, id)).single;
      await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'u', source: IntakeSource.family);

      await meds.deleteMedication(fam, id);
      expect(await meds.getMedication(fam, id), isNull);
      expect(await schedulesOf(id), isEmpty);
      final history = await intake.watchHistory(fam).first;
      expect(history.single.medicationName, 'Tansiyon');
    });

    test('düzenleme fotoğraf bağlantısını (photoPath) silmez', () async {
      final id = await meds.addMedication(
          fam, const Medication(id: '', customName: 'X', photoPath: 'yanlis'),
          uid: 'u');
      // Yeni ilaçta fotoğraf yoktur; photoPath'i yalnızca fotoğraf deposu yazar.
      expect((await meds.getMedication(fam, id))!.photoPath, isNull);
      await db
          .doc('families/$fam/medications/$id')
          .update({'photoPath': MedicationPhoto.pathFor(id)});
      final stale = (await meds.getMedication(fam, id))!
          .copyWith(dosage: '2 tablet', clearPhotoPath: true);
      await meds.updateMedication(fam, stale);
      await meds.saveWithTimes(fam, stale, ['09:00'], uid: 'u');
      final after = (await meds.getMedication(fam, id))!;
      expect(after.dosage, '2 tablet');
      expect(after.photoPath, MedicationPhoto.pathFor(id));
    });
  });

  group('IntakeRepository', () {
    late Medication med;
    late MedicationSchedule sch;

    setUp(() async {
      final id = await meds.saveWithTimes(
          fam, const Medication(id: '', customName: 'Tansiyon'), ['08:30'],
          uid: 'ahmet', startDate: DateTime(2026, 11, 1));
      med = (await meds.getMedication(fam, id))!;
      sch = (await meds.getSchedulesOf(fam, id)).single;
    });

    test('aldım: sabit kimlikle kayıt oluşur', () async {
      final r = await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'fatma', source: IntakeSource.elder);
      expect(r, MarkResult.recorded);
      final doc = await db
          .doc('families/$fam/intakeLogs/${sch.id}_2026-11-13')
          .get();
      expect(doc.data()!['status'], 'taken');
      expect(doc.data()!['source'], 'elder');
      expect(doc.data()!['medicationName'], 'Tansiyon');
      expect(doc.data()!['scheduledTime'], '08:30');
    });

    test('doz kilidi: ikinci "aldım" ilk kaydı değiştirmez', () async {
      await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'fatma', source: IntakeSource.elder);
      final first = (await db.doc('families/$fam/intakeLogs/${sch.id}_2026-11-13').get()).data()!;

      final r = await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'ahmet', source: IntakeSource.family);
      expect(r, MarkResult.alreadyTaken);
      final second = (await db.doc('families/$fam/intakeLogs/${sch.id}_2026-11-13').get()).data()!;
      expect(second['recordedBy'], 'fatma');
      expect(second['takenAt'], first['takenAt']);
      expect((await db.collection('families/$fam/intakeLogs').get()).docs, hasLength(1));
    });

    test('atladım sonra aldım: kayıt "alındı"ya çevrilir; geri al siler', () async {
      await intake.markSkipped(fam,
          medication: med, schedule: sch, day: now, uid: 'fatma', source: IntakeSource.elder);
      var logs = await intake.watchLogsForDay(fam, now).first;
      expect(logs.single.status, IntakeStatus.skipped);

      await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'fatma', source: IntakeSource.elder);
      logs = await intake.watchLogsForDay(fam, now).first;
      expect(logs.single.status, IntakeStatus.taken);

      await intake.undo(fam, schedule: sch, day: now);
      expect(await intake.watchLogsForDay(fam, now).first, isEmpty);
    });

    test('farklı günler ayrı kayıt olur; geçmiş en yeniden eskiye', () async {
      for (final d in [DateTime(2026, 11, 11), DateTime(2026, 11, 13), DateTime(2026, 11, 12)]) {
        await intake.markTaken(fam,
            medication: med, schedule: sch, day: d, uid: 'u', source: IntakeSource.elder);
      }
      await intake.markTaken(fam,
          medication: med, schedule: sch, day: DateTime(2026, 9, 1), uid: 'u', source: IntakeSource.elder);
      final h = await intake.watchHistory(fam, days: 30).first;
      expect(h.map((l) => l.scheduledDate), ['2026-11-13', '2026-11-12', '2026-11-11']);
    });

    test('günün dozları canlı birleşik liste olarak gelir', () async {
      final stream = intake.watchDosesForDay(fam, now);
      final first = await stream.first;
      expect(first.single.status, DoseStatus.pending); // 09:00 < 08:30+30dk
      await intake.markTaken(fam,
          medication: med, schedule: sch, day: now, uid: 'u', source: IntakeSource.elder);
      final second = await intake.watchDosesForDay(fam, now).first;
      expect(second.single.status, DoseStatus.taken);
      expect(second.single.log, isNotNull);
    });
  });

  group('buildDoses (saf hesap)', () {
    const tansiyon = Medication(id: 'm1', customName: 'Tansiyon');
    const seker = Medication(id: 'm2', customName: 'Şeker');
    const eski = Medication(id: 'm3', customName: 'Eski', active: false);
    MedicationSchedule s(String id, String med, String time, {List<int> days = const []}) =>
        MedicationSchedule(
            id: id,
            medicationId: med,
            time: time,
            timeSlot: TimeSlot.fromHour(int.parse(time.substring(0, 2))),
            startDate: '2026-11-01',
            daysOfWeek: days);

    final day = DateTime(2026, 11, 13); // Cuma
    final schedules = [
      s('s3', 'm2', '20:00'),
      s('s1', 'm1', '08:30'),
      s('s2', 'm2', '08:30'),
      s('s4', 'm3', '12:00'), // pasif ilaç
      s('s5', 'm1', '12:00', days: [1]), // sadece pazartesi
    ];
    final logs = [
      const IntakeLog(
          medicationId: 'm1',
          scheduleId: 's1',
          medicationName: 'Tansiyon',
          scheduledDate: '2026-11-13',
          scheduledTime: '08:30',
          status: IntakeStatus.taken,
          recordedBy: 'u',
          source: IntakeSource.elder),
    ];

    test('sıralama, filtreleme ve durumlar', () {
      final doses = IntakeRepository.buildDoses(
        medications: [tansiyon, seker, eski],
        schedules: schedules,
        logs: logs,
        day: day,
        now: DateTime(2026, 11, 13, 10, 0),
      );
      expect(doses.map((d) => '${d.schedule.time} ${d.medication.customName}'),
          ['08:30 Tansiyon', '08:30 Şeker', '20:00 Şeker']);
      expect(doses.map((d) => d.status),
          [DoseStatus.taken, DoseStatus.missed, DoseStatus.pending]);

      final summary = DaySummary.of(doses);
      expect(summary.total, 3);
      expect(summary.taken, 1);
      expect(summary.missed, 1);
      expect(summary.pending, 1);
      expect(summary.allDone, isFalse);
    });

    test('silinmiş ilacın saati listelenmez', () {
      final doses = IntakeRepository.buildDoses(
          medications: [tansiyon], schedules: [s('x', 'yok', '08:00')], logs: [], day: day);
      expect(doses, isEmpty);
    });
  });

  group('Acil kişiler ve sağlık ölçümleri', () {
    test('öncelikli kişi tek olur ve en üstte gelir', () async {
      final repo = EmergencyContactsRepository(firestore: db);
      await repo.addContact(fam, const EmergencyContact(
          id: '', name: 'Zeynep', relationship: 'Kızım', phoneNumber: '05550000001', isPrimary: true));
      final ahmet = await repo.addContact(fam, const EmergencyContact(
          id: '', name: 'Ahmet', relationship: 'Oğlum', phoneNumber: '0555 000 00 02'));
      var list = await repo.watchContacts(fam).first;
      expect(list.map((c) => c.name), ['Zeynep', 'Ahmet']);
      expect(list.last.phoneNumber, '05550000002');

      await repo.setPrimary(fam, ahmet);
      list = await repo.watchContacts(fam).first;
      expect(list.map((c) => c.name), ['Ahmet', 'Zeynep']);
      expect(list.where((c) => c.isPrimary), hasLength(1));

      await repo.deleteContact(fam, ahmet);
      expect((await repo.watchContacts(fam).first).single.name, 'Zeynep');
    });

    test('son ölçüm en yeni kayıttır', () async {
      final repo = HealthRecordsRepository(firestore: db);
      await repo.addRecord(fam, HealthRecord(
          id: '', measuredAt: DateTime(2026, 11, 12, 8), systolic: 130, diastolic: 85, recordedBy: 'u'));
      await repo.addRecord(fam, HealthRecord(
          id: '', measuredAt: DateTime(2026, 11, 13, 8), systolic: 120, diastolic: 80, pulse: 70, recordedBy: 'u'));
      final latest = await repo.watchLatest(fam).first;
      expect(latest!.summary, '120/80 mmHg · Nabız 70');
      expect(await repo.watchRecords(fam).first, hasLength(2));
    });
  });
}
