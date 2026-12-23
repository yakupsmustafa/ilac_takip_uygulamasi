import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

import '../models/models.dart';
import '../services/service_exception.dart';
import 'family_paths.dart';

/// Kaydedilmeye hazır, küçültülmüş fotoğraf.
class PreparedPhoto {
  const PreparedPhoto({
    required this.bytes,
    required this.contentType,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String contentType;
  final int width;
  final int height;
}

/// İlaç kutusu fotoğrafları (DATA_MODEL.md 3.9).
///
/// Fotoğraf telefonda küçültülür (uzun kenar en fazla [maxDimension] piksel,
/// hedef [targetBytes]) ve Firestore'da ayrı bir belgede tutulur; Firebase
/// Storage (ve kart gerektiren Blaze planı) gerekmez.
///
/// ```dart
/// final photos = MedicationPhotoRepository();
/// await photos.savePhoto(familyId, medicationId, await xfile.readAsBytes(), uid: uid);
/// final bytes = await photos.getPhotoBytes(familyId, medicationId); // Image.memory(bytes)
/// ```
class MedicationPhotoRepository {
  MedicationPhotoRepository({FirebaseFirestore? firestore})
      : _paths = FamilyPaths(firestore ?? FirebaseFirestore.instance);

  final FamilyPaths _paths;

  /// Uzun kenarın en fazla piksel sayısı (kutu yazısı okunabilsin diye).
  static const int maxDimension = 800;

  /// Sıkıştırmada hedeflenen boyut. Bunu aşamazsa [MedicationPhoto.maxBytes]
  /// sınırına kadar kabul edilir.
  static const int targetBytes = 300 * 1024;

  /// Telefonda çekilen ham fotoğrafın kabul edilen en büyük boyutu.
  static const int maxInputBytes = 20 * 1024 * 1024;

  DocumentReference<Map<String, dynamic>> _photoRef(
          String familyId, String medicationId) =>
      _paths.medicationPhotos(familyId).doc(medicationId);

  // ---------------------------------------------------------------- Yazma

  /// Fotoğrafı küçültüp kaydeder ve ilacın `photoPath` alanını aynı işlemde
  /// günceller. Eski fotoğraf varsa yerine geçer.
  Future<void> savePhoto(
    String familyId,
    String medicationId,
    Uint8List rawBytes, {
    required String uid,
  }) async {
    final prepared = await preparePhoto(rawBytes);
    try {
      final photo = MedicationPhoto(
        medicationId: medicationId,
        bytes: prepared.bytes,
        contentType: prepared.contentType,
        width: prepared.width,
        height: prepared.height,
        updatedBy: uid,
      );
      final batch = _paths.db.batch()
        ..set(_photoRef(familyId, medicationId), photo.toMap())
        ..update(_paths.medications(familyId).doc(medicationId), {
          'photoPath': MedicationPhoto.pathFor(medicationId),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// Fotoğrafı siler ve ilacın `photoPath` alanını boşaltır.
  Future<void> deletePhoto(String familyId, String medicationId) async {
    try {
      final batch = _paths.db.batch()
        ..delete(_photoRef(familyId, medicationId))
        ..update(_paths.medications(familyId).doc(medicationId), {
          'photoPath': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      await batch.commit();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ---------------------------------------------------------------- Okuma

  /// Fotoğrafı getirir; yoksa null.
  Future<MedicationPhoto?> getPhoto(String familyId, String medicationId) async {
    try {
      final snap = await _photoRef(familyId, medicationId).get();
      final data = snap.data();
      return data == null ? null : MedicationPhoto.fromMap(snap.id, data);
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  /// `Image.memory` için yalnızca baytlar; fotoğraf yoksa null.
  Future<Uint8List?> getPhotoBytes(String familyId, String medicationId) async =>
      (await getPhoto(familyId, medicationId))?.bytes;

  /// Fotoğrafı canlı dinler (başka telefondan değiştirilirse güncellenir).
  Stream<MedicationPhoto?> watchPhoto(String familyId, String medicationId) =>
      _photoRef(familyId, medicationId).snapshots().map((s) {
        final data = s.data();
        return data == null ? null : MedicationPhoto.fromMap(s.id, data);
      });

  // ---------------------------------------------------------- Küçültme

  /// Ham fotoğrafı kaydedilecek hâle getirir (arka planda çalışır, ekran
  /// donmaz). Desteklenmeyen veya çok büyük dosyada [ServiceException].
  static Future<PreparedPhoto> preparePhoto(Uint8List rawBytes) async {
    if (rawBytes.isEmpty) {
      throw const ServiceException('photo-empty', 'Fotoğraf okunamadı.');
    }
    if (rawBytes.length > maxInputBytes) {
      throw const ServiceException('photo-too-large',
          'Fotoğraf çok büyük. Lütfen daha küçük bir fotoğraf seçin.');
    }
    final PreparedPhoto? result;
    try {
      result = await compute(_prepareSync, rawBytes);
    } catch (e) {
      throw ServiceException('photo-unreadable',
          'Fotoğraf işlenemedi. Lütfen başka bir fotoğraf deneyin.',
          cause: e);
    }
    if (result == null) {
      throw const ServiceException('photo-format',
          'Bu fotoğraf biçimi desteklenmiyor. Lütfen JPEG veya PNG seçin.');
    }
    return result;
  }
}

/// [MedicationPhotoRepository.preparePhoto]'nun ayrı isolate'te çalışan
/// kısmı. Çözülemeyen dosyada null, sınıra sığmazsa hata döner.
PreparedPhoto? _prepareSync(Uint8List raw) {
  const maxDim = MedicationPhotoRepository.maxDimension;
  const target = MedicationPhotoRepository.targetBytes;

  final decoded = img.decodeImage(raw);
  if (decoded == null) return null;

  // Zaten küçük bir JPEG ise olduğu gibi kullan (kalite kaybı olmasın).
  if (MedicationPhoto.detectContentType(raw) == MedicationPhoto.jpeg &&
      raw.length <= target &&
      decoded.width <= maxDim &&
      decoded.height <= maxDim) {
    return PreparedPhoto(
      bytes: raw,
      contentType: MedicationPhoto.jpeg,
      width: decoded.width,
      height: decoded.height,
    );
  }

  // Telefonun döndürme bilgisini (EXIF) piksellere uygula, sonra küçült.
  var image = img.bakeOrientation(decoded);
  if (image.width > maxDim || image.height > maxDim) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxDim)
        : img.copyResize(image, height: maxDim);
  }

  // JPEG saydamlık taşımaz: saydam PNG'ler beyaz zemine oturtulur.
  if (image.hasAlpha) {
    final background = img.Image(width: image.width, height: image.height);
    img.fill(background, color: img.ColorRgb8(255, 255, 255));
    image = img.compositeImage(background, image);
  }

  Uint8List? best;
  for (final quality in const [85, 75, 65, 55, 45]) {
    final encoded = img.encodeJpg(image, quality: quality);
    best = encoded;
    if (encoded.length <= target) break;
  }
  if (best == null || best.length > MedicationPhoto.maxBytes) {
    throw StateError('Fotoğraf ${MedicationPhoto.maxBytes} bayta sığmadı');
  }
  return PreparedPhoto(
    bytes: best,
    contentType: MedicationPhoto.jpeg,
    width: image.width,
    height: image.height,
  );
}
