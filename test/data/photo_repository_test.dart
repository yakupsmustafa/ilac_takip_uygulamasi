import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:its/data/models/models.dart';
import 'package:its/data/repositories/repositories.dart';
import 'package:its/data/services/family_service.dart';
import 'package:its/data/services/service_exception.dart';

const fam = 'fam1';

/// Desenli (iyi sıkışmayan) test fotoğrafı.
img.Image _pattern(int w, int h, {bool alpha = false}) {
  final image = img.Image(width: w, height: h, numChannels: alpha ? 4 : 3);
  for (final p in image) {
    p
      ..r = (p.x * 7 + p.y * 3) % 256
      ..g = (p.x * p.y) % 256
      ..b = (p.y * 11) % 256;
    if (alpha) p.a = p.x < w ~/ 2 ? 0 : 255;
  }
  return image;
}

Uint8List _jpg(int w, int h, {int quality = 95}) =>
    img.encodeJpg(_pattern(w, h), quality: quality);

void main() {
  late FakeFirebaseFirestore db;
  late MedicationsRepository meds;
  late MedicationPhotoRepository photos;
  late String medId;

  setUp(() async {
    db = FakeFirebaseFirestore();
    meds = MedicationsRepository(firestore: db);
    photos = MedicationPhotoRepository(firestore: db);
    medId = await meds.addMedication(
      fam,
      const Medication(id: '', customName: 'Tansiyon'),
      uid: 'ahmet',
    );
  });

  Matcher throwsCode(String code) =>
      throwsA(isA<ServiceException>().having((e) => e.code, 'code', code));

  test(
    'aile formu fotoğrafı saatlerle kaydeder, düzenleme diğer alanları korur',
    () async {
      final photo = await MedicationPhotoRepository.preparePhoto(
        _jpg(200, 120),
      );
      final id = await meds.saveWithTimes(
        fam,
        const Medication(
          id: '',
          customName: 'Demo',
          dosage: 'Test',
          colorTag: ColorTag.mavi,
        ),
        ['11:30'],
        uid: 'u',
        photo: photo,
      );
      expect(await photos.getPhotoBytes(fam, id), photo.bytes);
      final edited = Medication(
        id: id,
        customName: 'Güncel',
        expiryMonth: '2032-01',
      );
      await meds.saveWithTimes(
        fam,
        edited,
        ['11:30', '19:00'],
        uid: 'u',
        familyFormOnly: true,
      );
      final current = (await meds.getMedication(fam, id))!;
      expect(current.dosage, 'Test');
      expect(current.colorTag, ColorTag.mavi);
      expect(current.photoPath, isNotNull);
      expect(current.expiryMonth, '2032-01');
      expect(await meds.getSchedulesOf(fam, id), hasLength(2));
      await meds.saveWithTimes(
        fam,
        edited,
        ['11:30'],
        uid: 'u',
        removePhoto: true,
        familyFormOnly: true,
      );
      expect(await photos.getPhotoBytes(fam, id), isNull);
      expect((await meds.getMedication(fam, id))!.photoPath, isNull);
    },
  );

  group('Küçültme (preparePhoto)', () {
    test('büyük fotoğraf 800 piksele iner ve sınırın altında kalır', () async {
      final raw = _jpg(3000, 2000);
      final p = await MedicationPhotoRepository.preparePhoto(raw);
      expect(p.contentType, MedicationPhoto.jpeg);
      expect(p.width, 800);
      expect(p.height, 533);
      expect(p.bytes.length, lessThanOrEqualTo(MedicationPhoto.maxBytes));
      expect(p.bytes.length, lessThan(raw.length));
      expect(MedicationPhoto.detectContentType(p.bytes), MedicationPhoto.jpeg);
    });

    test('dikey fotoğrafta uzun kenar yüksekliktir', () async {
      final p = await MedicationPhotoRepository.preparePhoto(_jpg(1000, 2000));
      expect((p.width, p.height), (400, 800));
    });

    test('zaten küçük JPEG olduğu gibi kalır (kalite kaybı yok)', () async {
      final raw = _jpg(600, 450, quality: 70); // image_picker çıktısı gibi
      final p = await MedicationPhotoRepository.preparePhoto(raw);
      expect(p.bytes, raw);
      expect((p.width, p.height), (600, 450));
    });

    test('saydam PNG beyaz zeminli JPEG olur', () async {
      final raw = img.encodePng(_pattern(1200, 900, alpha: true));
      final p = await MedicationPhotoRepository.preparePhoto(raw);
      expect(p.contentType, MedicationPhoto.jpeg);
      expect(p.width, 800);
      final back = img.decodeJpg(p.bytes)!;
      final corner = back.getPixel(5, 5); // saydam yarı → beyaz
      expect(corner.r, greaterThan(240));
      expect(corner.g, greaterThan(240));
      expect(corner.b, greaterThan(240));
    });

    test('fotoğraf olmayan dosya ve boş dosya reddedilir', () async {
      expect(
        () => MedicationPhotoRepository.preparePhoto(
          Uint8List.fromList(List.filled(100, 7)),
        ),
        throwsCode('photo-format'),
      );
      expect(
        () => MedicationPhotoRepository.preparePhoto(Uint8List(0)),
        throwsCode('photo-empty'),
      );
    });
  });

  group('MedicationPhotoRepository', () {
    test('kaydetme: fotoğraf belgesi ve photoPath birlikte yazılır', () async {
      await photos.savePhoto(fam, medId, _jpg(2000, 1500), uid: 'fatma');
      final photo = (await photos.getPhoto(fam, medId))!;
      expect(photo.updatedBy, 'fatma');
      expect(photo.width, 800);
      expect(photo.bytes, isNotEmpty);
      final doc = await db.doc('families/$fam/medicationPhotos/$medId').get();
      expect(doc.data()!['sizeBytes'], photo.bytes.length);
      expect(doc.data()!['contentType'], 'image/jpeg');
      expect(
        (await meds.getMedication(fam, medId))!.photoPath,
        'medicationPhotos/$medId',
      );
    });

    test('yeni fotoğraf eskisinin yerine geçer', () async {
      await photos.savePhoto(fam, medId, _jpg(600, 450), uid: 'u');
      await photos.savePhoto(fam, medId, _jpg(300, 300), uid: 'u');
      expect((await photos.getPhoto(fam, medId))!.width, 300);
      expect(
        (await db.collection('families/$fam/medicationPhotos').get()).size,
        1,
      );
    });

    test('silme: fotoğraf gider, photoPath boşalır', () async {
      await photos.savePhoto(fam, medId, _jpg(600, 450), uid: 'u');
      await photos.deletePhoto(fam, medId);
      expect(await photos.getPhotoBytes(fam, medId), isNull);
      expect((await meds.getMedication(fam, medId))!.photoPath, isNull);
    });

    test('canlı dinleme fotoğraf eklenince ve silinince değişir', () async {
      final events = photos.watchPhoto(fam, medId).map((p) => p?.width);
      expectLater(events, emitsInOrder([null, 600, null]));
      await Future<void>.delayed(Duration.zero);
      await photos.savePhoto(fam, medId, _jpg(600, 450), uid: 'u');
      await photos.deletePhoto(fam, medId);
    });

    test('ilaç silinince fotoğrafı da silinir', () async {
      await photos.savePhoto(fam, medId, _jpg(600, 450), uid: 'u');
      await meds.deleteMedication(fam, medId);
      expect(await photos.getPhoto(fam, medId), isNull);
    });

    test('aile silinirken fotoğraflar da temizlenir', () async {
      expect(FamilyService.subcollections, contains('medicationPhotos'));
    });
  });

  group('MedicationPhoto modeli', () {
    test('biçim tanıma', () {
      expect(
        MedicationPhoto.detectContentType(_jpg(10, 10)),
        MedicationPhoto.jpeg,
      );
      expect(
        MedicationPhoto.detectContentType(img.encodePng(_pattern(10, 10))),
        MedicationPhoto.png,
      );
      expect(
        MedicationPhoto.detectContentType(Uint8List.fromList([1, 2, 3])),
        isNull,
      );
    });

    test('sınır ve biçim kontrolü', () {
      MedicationPhoto make(Uint8List b, [String type = MedicationPhoto.jpeg]) =>
          MedicationPhoto(
            medicationId: 'm1',
            bytes: b,
            contentType: type,
            updatedBy: 'u',
          );
      final ok = Uint8List(MedicationPhoto.maxBytes)
        ..setAll(0, [0xFF, 0xD8, 0xFF]);
      expect(make(ok).toMap()['sizeBytes'], MedicationPhoto.maxBytes);
      final big = Uint8List(MedicationPhoto.maxBytes + 1)
        ..setAll(0, [0xFF, 0xD8, 0xFF]);
      expect(() => make(big).toMap(), throwsArgumentError);
      expect(() => make(ok, MedicationPhoto.png).toMap(), throwsArgumentError);
      expect(() => make(Uint8List(0)).toMap(), throwsArgumentError);
    });
  });
}
