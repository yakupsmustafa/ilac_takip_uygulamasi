import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its/data/models/models.dart';

void main() {
  final created = DateTime(2026, 11, 13, 9, 15);

  group('Seçenekler (enum)', () {
    test('kod → değer → kod', () {
      for (final v in TimeSlot.values) {
        expect(TimeSlot.fromCode(v.code), v);
      }
      expect(MealRelation.fromCode('tok'), MealRelation.tok);
      expect(ColorTag.fromCode('mor')!.label, 'Mor');
    });

    test('bilinmeyen veya boş kod null döner', () {
      expect(ColorTag.fromCode('turuncu'), isNull);
      expect(UserRole.fromCode(null), isNull);
    });

    test('saatten vakit: sınır değerleri', () {
      expect(TimeSlot.fromHour(4), TimeSlot.gece);
      expect(TimeSlot.fromHour(5), TimeSlot.sabah);
      expect(TimeSlot.fromHour(10), TimeSlot.sabah);
      expect(TimeSlot.fromHour(11), TimeSlot.ogle);
      expect(TimeSlot.fromHour(15), TimeSlot.ogle);
      expect(TimeSlot.fromHour(16), TimeSlot.aksam);
      expect(TimeSlot.fromHour(20), TimeSlot.aksam);
      expect(TimeSlot.fromHour(21), TimeSlot.gece);
      expect(TimeSlot.fromHour(0), TimeSlot.gece);
    });
  });

  group('Biçimler', () {
    test('gün anahtarı', () {
      expect(Formats.dayKey(DateTime(2026, 3, 7)), '2026-03-07');
      expect(Formats.parseDayKey('2026-03-07'), DateTime(2026, 3, 7));
      expect(Formats.isDayKey('2026-02-30'), isFalse);
      expect(Formats.isDayKey('13.11.2026'), isFalse);
    });

    test('saat', () {
      expect(Formats.time(8, 5), '08:05');
      expect(Formats.parseTime('20:30'), (20, 30));
      expect(Formats.isTime('24:00'), isFalse);
      expect(Formats.isTime('8:30'), isFalse);
      expect(() => Formats.time(25, 0), throwsRangeError);
    });

    test('son kullanma ayı dönüşümleri', () {
      expect(Formats.expiryFromDisplay('12/2027'), '2027-12');
      expect(Formats.expiryFromDisplay('3/2028'), '2028-03');
      expect(Formats.expiryFromDisplay('2028-03'), '2028-03');
      expect(Formats.expiryFromDisplay('13/2028'), isNull);
      expect(Formats.expiryToDisplay('2027-12'), '12/2027');
      expect(Formats.expiryFromDate(DateTime(2027, 6, 15)), '2027-06');
    });

    test('son kullanma: ayın sonuna kadar geçerli', () {
      expect(Formats.isExpired('2027-12', now: DateTime(2027, 12, 31, 23, 59)),
          isFalse);
      expect(Formats.isExpired('2027-12', now: DateTime(2028, 1, 1)), isTrue);
    });

    test('Timestamp dönüşümü', () {
      final ts = Timestamp.fromDate(created);
      expect(Formats.toDate(ts), created);
      expect(Formats.toDate(null), isNull);
      expect(Formats.timestampOrServer(null), isA<FieldValue>());
      expect(Formats.timestampOrServer(created), ts);
    });
  });

  group('Medication', () {
    final med = Medication(
      id: 'med1',
      customName: 'Sabah Tansiyon İlacı',
      officialName: 'CO-DIOVAN 160/12,5 MG',
      barcode: '8699504091234',
      purpose: 'Tansiyon için',
      dosage: '1 tablet',
      mealRelation: MealRelation.ac,
      colorTag: ColorTag.kirmizi,
      pillShape: PillShape.yuvarlak,
      expiryMonth: '2028-12',
      notifyFamilyOnTaken: true,
      createdBy: 'uid_ahmet',
      createdAt: created,
      updatedAt: created,
    );

    test('Firestore\'a yazılıp geri okunduğunda aynı kalır', () {
      final map = med.toMap();
      expect(map['mealRelation'], 'ac');
      expect(map['colorTag'], 'kirmizi');
      expect(map['createdAt'], isA<Timestamp>());

      final back = Medication.fromMap('med1', map);
      expect(back.customName, med.customName);
      expect(back.officialName, med.officialName);
      expect(back.mealRelation, MealRelation.ac);
      expect(back.colorTag, ColorTag.kirmizi);
      expect(back.pillShape, PillShape.yuvarlak);
      expect(back.expiryMonth, '2028-12');
      expect(back.expiryDisplay, '12/2028');
      expect(back.notifyFamilyOnTaken, isTrue);
      expect(back.createdAt, created);
      expect(back.active, isTrue);
    });

    test('tarih verilmezse sunucu saati yazılır', () {
      final map = Medication(id: '', customName: 'X').toMap();
      expect(map['createdAt'], isA<FieldValue>());
      expect(map['updatedAt'], isA<FieldValue>());
    });

    test('hatalı veri yazılmaz', () {
      expect(() => Medication(id: '', customName: '  ').toMap(),
          throwsArgumentError);
      expect(
          () => Medication(id: '', customName: 'X', expiryMonth: '12/2027')
              .toMap(),
          throwsArgumentError);
    });

    test('bozuk veya eksik belge ekranı çökertmez', () {
      final m = Medication.fromMap('x', {'expiryMonth': 'çöp', 'colorTag': 'turuncu'});
      expect(m.expiryMonth, isNull);
      expect(m.colorTag, isNull);
      expect(m.customName, '');
      expect(m.active, isTrue);
    });

    test('copyWith ve alan temizleme', () {
      final c = med.copyWith(dosage: '2 tablet', clearPhotoPath: true);
      expect(c.dosage, '2 tablet');
      expect(c.customName, med.customName);
      expect(c.photoPath, isNull);
      expect(med.copyWith(clearExpiryMonth: true).expiryMonth, isNull);
    });

    test('son kullanma kontrolü', () {
      expect(med.isExpired(now: DateTime(2029, 1, 1)), isTrue);
      expect(med.isExpired(now: DateTime(2028, 12, 15)), isFalse);
    });
  });

  group('MedicationSchedule', () {
    test('saatten vakit otomatik bulunur', () {
      final s = MedicationSchedule.create(
          medicationId: 'med1', time: '20:00', startDate: DateTime(2026, 11, 1));
      expect(s.timeSlot, TimeSlot.aksam);
      expect(s.startDate, '2026-11-01');
      expect(s.hour, 20);
      expect(s.minute, 0);
    });

    test('hangi günlerde geçerli', () {
      final s = MedicationSchedule(
        id: 's1',
        medicationId: 'med1',
        time: '08:30',
        timeSlot: TimeSlot.sabah,
        startDate: '2026-11-10',
        endDate: '2026-11-20',
        daysOfWeek: const [1, 3, 5], // Pzt, Çar, Cum
      );
      expect(s.isDueOn(DateTime(2026, 11, 9)), isFalse); // başlamadan önce
      expect(s.isDueOn(DateTime(2026, 11, 11)), isTrue); // Çarşamba
      expect(s.isDueOn(DateTime(2026, 11, 12)), isFalse); // Perşembe
      expect(s.isDueOn(DateTime(2026, 11, 23)), isFalse); // bittikten sonra
      expect(s.copyWith(active: false).isDueOn(DateTime(2026, 11, 11)), isFalse);
      expect(s.scheduledAt(DateTime(2026, 11, 11)), DateTime(2026, 11, 11, 8, 30));
    });

    test('boş gün listesi = her gün', () {
      final s = MedicationSchedule.create(
          medicationId: 'med1', time: '08:00', startDate: DateTime(2026, 1, 1));
      expect(s.isDueOn(DateTime(2026, 11, 15)), isTrue);
    });

    test('yazılıp okunduğunda aynı kalır, günler sıralanır', () {
      final s = MedicationSchedule(
        id: 's1',
        medicationId: 'med1',
        time: '12:30',
        timeSlot: TimeSlot.ogle,
        startDate: '2026-11-13',
        daysOfWeek: const [5, 1],
        createdAt: created,
      );
      final map = s.toMap();
      expect(map['daysOfWeek'], [1, 5]);
      final back = MedicationSchedule.fromMap('s1', map);
      expect(back.time, '12:30');
      expect(back.timeSlot, TimeSlot.ogle);
      expect(back.endDate, isNull);
    });

    test('hatalı veri yazılmaz', () {
      MedicationSchedule bad({String time = '08:00', List<int> days = const []}) =>
          MedicationSchedule(
            id: '',
            medicationId: 'm',
            time: time,
            timeSlot: TimeSlot.sabah,
            startDate: '2026-11-13',
            daysOfWeek: days,
          );
      expect(() => bad(time: '8:00').toMap(), throwsArgumentError);
      expect(() => bad(days: const [0]).toMap(), throwsArgumentError);
    });
  });

  group('IntakeLog', () {
    IntakeLog log(IntakeStatus status) => IntakeLog(
          medicationId: 'med1',
          scheduleId: 'sch1',
          medicationName: 'Sabah Tansiyon İlacı',
          scheduledDate: '2026-11-13',
          scheduledTime: '08:30',
          status: status,
          recordedBy: 'uid_fatma',
          source: IntakeSource.elder,
          takenAt: created,
        );

    test('belge kimliği saat ve günden oluşur', () {
      expect(IntakeLog.docIdFor('sch1', '2026-11-13'), 'sch1_2026-11-13');
      expect(log(IntakeStatus.taken).docId, 'sch1_2026-11-13');
      expect(() => IntakeLog.docIdFor('sch1', '13/11/2026'), throwsArgumentError);
    });

    test('yazılıp okunduğunda aynı kalır', () {
      final back = IntakeLog.fromMap(log(IntakeStatus.skipped).toMap());
      expect(back.status, IntakeStatus.skipped);
      expect(back.source, IntakeSource.elder);
      expect(back.takenAt, created);
      expect(back.docId, 'sch1_2026-11-13');
    });

    test('durum hesabı: 30 dakika kuralı', () {
      final at = DateTime(2026, 11, 13, 8, 30);
      DoseStatus s(DateTime now, [IntakeLog? l]) =>
          IntakeLog.statusFor(log: l, scheduledAt: at, now: now);

      expect(s(DateTime(2026, 11, 13, 8, 0)), DoseStatus.pending);
      expect(s(DateTime(2026, 11, 13, 9, 0)), DoseStatus.pending); // tam 30 dk
      expect(s(DateTime(2026, 11, 13, 9, 1)), DoseStatus.missed);
      expect(s(DateTime(2026, 11, 13, 9, 1), log(IntakeStatus.taken)),
          DoseStatus.taken);
      expect(s(DateTime(2026, 11, 13, 7, 0), log(IntakeStatus.skipped)),
          DoseStatus.skipped);
    });
  });

  group('InviteCode', () {
    test('üretilen kod kurala uyar', () {
      for (var i = 0; i < 200; i++) {
        final code = InviteCode.generate();
        expect(InviteCode.isValidFormat(code), isTrue, reason: code);
        expect(code, isNot(matches(RegExp('[01OIL]'))));
      }
    });

    test('kullanıcının yazdığı kod düzeltilir', () {
      expect(InviteCode.normalize(' k7m 2qx '), 'K7M2QX');
      expect(InviteCode.isValidFormat('K7M2Q'), isFalse);
      expect(InviteCode.isValidFormat('K7M2Q0'), isFalse); // 0 yok
    });

    test('süre ve tek kullanım', () {
      final code = InviteCode(
        code: 'K7M2QX',
        familyId: 'fam1',
        elderName: 'Fatma',
        type: InviteType.elder,
        createdBy: 'uid_ahmet',
        createdAt: created,
        expiresAt: created.add(InviteCode.validFor),
      );
      expect(code.isUsable(now: created.add(const Duration(hours: 23))), isTrue);
      expect(code.isUsable(now: created.add(const Duration(hours: 24))), isFalse);

      final back = InviteCode.fromMap('K7M2QX', code.toMap());
      expect(back.type, InviteType.elder);
      expect(back.elderName, 'Fatma');
      expect(back.expiresAt, created.add(InviteCode.validFor));
      expect(back.isUsed, isFalse);
    });
  });

  group('Diğer modeller', () {
    test('AppUser', () {
      final u = AppUser(
        uid: 'u1',
        role: UserRole.elder,
        displayName: 'Fatma',
        familyIds: const ['fam1'],
        createdAt: created,
      );
      final map = u.toMap();
      expect(map.containsKey('email'), isFalse);
      final back = AppUser.fromMap('u1', map);
      expect(back.isElder, isTrue);
      expect(back.familyIds, ['fam1']);
    });

    test('Family', () {
      final f = Family(
        id: 'fam1',
        elderName: 'Fatma Yılmaz',
        memberUids: const ['u1'],
        createdBy: 'u1',
        createdAt: created,
      );
      final back = Family.fromMap('fam1', f.toMap());
      expect(back.hasElderDevice, isFalse);
      expect(back.isMember('u1'), isTrue);
      expect(back.isElder('u1'), isFalse);
    });

    test('EmergencyContact telefon temizleme', () {
      expect(EmergencyContact.normalizePhone('0555 123 45 67'), '05551234567');
      expect(EmergencyContact.normalizePhone('+90 (555) 123-45-67'),
          '+905551234567');
      final c = EmergencyContact(
          id: '', name: 'Ahmet', relationship: 'Oğlum', phoneNumber: '0555 123 45 67');
      expect(c.toMap()['phoneNumber'], '05551234567');
      expect(() => c.copyWith(phoneNumber: '12').toMap(), throwsArgumentError);
    });

    test('HealthRecord', () {
      final r = HealthRecord(
        id: 'r1',
        measuredAt: created,
        systolic: 120,
        diastolic: 80,
        pulse: 72,
        recordedBy: 'u1',
      );
      expect(r.summary, '120/80 mmHg · Nabız 72');
      final back = HealthRecord.fromMap('r1', r.toMap());
      expect(back.systolic, 120);
      expect(back.bloodSugar, isNull);
      expect(
          () => HealthRecord(
                  id: '', measuredAt: created, systolic: 120, recordedBy: 'u1')
              .toMap(),
          throwsArgumentError);
      expect(
          () => HealthRecord(id: '', measuredAt: created, recordedBy: 'u1').toMap(),
          throwsArgumentError);
    });

    // Sınırlar firestore.rules ile aynı (validation.test.js).
    test('HealthRecord değer aralıkları', () {
      HealthRecord rec(
              {int? sys, int? dia, int? pulse, int? sugar, String? note}) =>
          HealthRecord(
              id: '',
              measuredAt: created,
              systolic: sys,
              diastolic: dia,
              pulse: pulse,
              bloodSugar: sugar,
              note: note,
              recordedBy: 'u1');
      expect(rec(sys: 300, dia: 200).toMap()['systolic'], 300);
      expect(rec(pulse: 20).toMap()['pulse'], 20);
      expect(() => rec(sys: 301, dia: 80).toMap(), throwsArgumentError);
      expect(() => rec(sys: 120, dia: 29).toMap(), throwsArgumentError);
      expect(() => rec(sys: 80, dia: 120).toMap(), throwsArgumentError);
      expect(() => rec(sys: 80, dia: 80).toMap(), throwsArgumentError);
      expect(() => rec(pulse: 251).toMap(), throwsArgumentError);
      expect(() => rec(sugar: 801).toMap(), throwsArgumentError);
      expect(() => rec(pulse: 70, note: 'a' * 501).toMap(), throwsArgumentError);
    });

    test('EmergencyContact uzunluk sınırları', () {
      final c = EmergencyContact(
          id: '', name: 'Ahmet', relationship: 'Oğlum', phoneNumber: '05551234567');
      expect(c.copyWith(phoneNumber: '1' * 15).toMap()['phoneNumber'], '1' * 15);
      expect(() => c.copyWith(phoneNumber: '1' * 16).toMap(), throwsArgumentError);
      expect(() => c.copyWith(name: 'a' * 101).toMap(), throwsArgumentError);
      expect(() => c.copyWith(relationship: 'a' * 51).toMap(), throwsArgumentError);
    });

    test('Medication metin uzunlukları', () {
      final m = Medication(id: '', customName: 'a' * 100, createdBy: 'u1');
      expect(m.toMap()['customName'], 'a' * 100);
      expect(() => m.copyWith(customName: 'a' * 101).toMap(), throwsArgumentError);
      expect(() => m.copyWith(barcode: '1' * 51).toMap(), throwsArgumentError);
      expect(() => m.copyWith(note: 'a' * 1001).toMap(), throwsArgumentError);
    });
  });
}
