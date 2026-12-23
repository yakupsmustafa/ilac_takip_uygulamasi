import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'formats.dart';

/// `families/{familyId}/medicationPhotos/{medicationId}` — ilaç kutusunun
/// küçültülmüş fotoğrafı (DATA_MODEL.md 3.9).
///
/// Fotoğraf, ilaç listesi her yüklendiğinde boşuna inmesin diye ilaç
/// belgesinde değil, aynı kimlikle bu ayrı belgede tutulur. İlaçta fotoğraf
/// olduğunu `Medication.photoPath` gösterir.
class MedicationPhoto {
  const MedicationPhoto({
    required this.medicationId,
    required this.bytes,
    required this.contentType,
    required this.updatedBy,
    this.width,
    this.height,
    this.updatedAt,
  });

  /// Firestore belgesi en fazla 1 MiB olabilir; diğer alanlara pay bırakılır.
  /// Kurallar (firestore.rules) aynı sınırı uygular.
  static const int maxBytes = 700 * 1024;

  /// Desteklenen biçimler.
  static const String jpeg = 'image/jpeg';
  static const String png = 'image/png';

  /// İlaç belgesindeki `photoPath` değeri (fotoğraf varsa).
  static String pathFor(String medicationId) => 'medicationPhotos/$medicationId';

  final String medicationId;
  final Uint8List bytes;
  final String contentType;
  final int? width;
  final int? height;
  final String updatedBy;
  final DateTime? updatedAt;

  /// Dosyanın ilk baytlarına bakarak biçimi bulur; desteklenmiyorsa null.
  static String? detectContentType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return jpeg;
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return png;
    }
    return null;
  }

  factory MedicationPhoto.fromMap(String medicationId, Map<String, dynamic> map) {
    final data = map['data'];
    return MedicationPhoto(
      medicationId: medicationId,
      bytes: data is Blob ? data.bytes : Uint8List(0),
      contentType: (map['contentType'] as String?) ?? jpeg,
      width: (map['width'] as num?)?.toInt(),
      height: (map['height'] as num?)?.toInt(),
      updatedBy: (map['updatedBy'] as String?) ?? '',
      updatedAt: Formats.toDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    if (bytes.isEmpty) throw ArgumentError('Fotoğraf boş olamaz');
    if (bytes.length > maxBytes) {
      throw ArgumentError('Fotoğraf en fazla ${maxBytes ~/ 1024} KB olabilir');
    }
    if (detectContentType(bytes) != contentType) {
      throw ArgumentError('Fotoğraf biçimi içerikle uyuşmuyor: $contentType');
    }
    if (updatedBy.isEmpty) throw ArgumentError('updatedBy boş olamaz');
    return {
      'data': Blob(bytes),
      'contentType': contentType,
      'sizeBytes': bytes.length,
      'width': width,
      'height': height,
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
