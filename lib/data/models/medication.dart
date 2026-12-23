import 'enums.dart';
import 'formats.dart';

/// `families/{familyId}/medications/{medicationId}` — ilaç kartı
/// (DATA_MODEL.md 3.3). Yaman'ın, Hikmet'in ve Joud'un ilaç alanlarının
/// birleşimidir.
///
/// Not: Yaman'ın `lib/medication_model.dart` dosyasında da `Medication`
/// adında eski bir sınıf var. Aynı dosyada ikisi birden gerekirse
/// `import 'data/models/models.dart' as data;` gibi önek kullanın.
class Medication {
  const Medication({
    required this.id,
    required this.customName,
    this.officialName,
    this.barcode,
    this.activeIngredient,
    this.purpose,
    this.dosage,
    this.mealRelation,
    this.colorTag,
    this.pillShape,
    this.visualDescription,
    this.expiryMonth,
    this.photoPath,
    this.notifyFamilyOnTaken = false,
    this.note,
    this.active = true,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  /// Yeni (henüz kaydedilmemiş) ilaçlarda boş string.
  final String id;

  /// Kullanıcının verdiği ad (ör. "Sabah Tansiyon İlacı").
  final String customName;

  /// TİTCK listesindeki resmî ürün adı.
  final String? officialName;

  /// 13 haneli barkod.
  final String? barcode;
  final String? activeIngredient;
  final String? purpose;
  final String? dosage;
  final MealRelation? mealRelation;
  final ColorTag? colorTag;
  final PillShape? pillShape;
  final String? visualDescription;

  /// Son kullanma ayı, `"YYYY-MM"`.
  final String? expiryMonth;

  /// Fotoğraf varsa `"medicationPhotos/{id}"` (bkz. [MedicationPhoto]); yalnızca
  /// MedicationPhotoRepository yazar.
  final String? photoPath;
  final bool notifyFamilyOnTaken;
  final String? note;
  final bool active;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Ekranda gösterilecek ad: özel ad, yoksa resmî ad.
  String get displayName =>
      customName.isNotEmpty ? customName : (officialName ?? '');

  /// Son kullanma ayı ekran biçiminde (`"MM/YYYY"`), yoksa null.
  String? get expiryDisplay =>
      expiryMonth == null ? null : Formats.expiryToDisplay(expiryMonth!);

  bool isExpired({DateTime? now}) =>
      expiryMonth != null && Formats.isExpired(expiryMonth!, now: now);

  factory Medication.fromMap(String id, Map<String, dynamic> map) {
    final expiry = map['expiryMonth'] as String?;
    return Medication(
      id: id,
      customName: (map['customName'] as String?) ?? '',
      officialName: map['officialName'] as String?,
      barcode: map['barcode'] as String?,
      activeIngredient: map['activeIngredient'] as String?,
      purpose: map['purpose'] as String?,
      dosage: map['dosage'] as String?,
      mealRelation: MealRelation.fromCode(map['mealRelation'] as String?),
      colorTag: ColorTag.fromCode(map['colorTag'] as String?),
      pillShape: PillShape.fromCode(map['pillShape'] as String?),
      visualDescription: map['visualDescription'] as String?,
      // Bozuk bir değer ekranı çökertmesin diye geçersizse yok sayılır.
      expiryMonth: Formats.isExpiryMonth(expiry) ? expiry : null,
      photoPath: map['photoPath'] as String?,
      notifyFamilyOnTaken: (map['notifyFamilyOnTaken'] as bool?) ?? false,
      note: map['note'] as String?,
      active: (map['active'] as bool?) ?? true,
      createdBy: (map['createdBy'] as String?) ?? '',
      createdAt: Formats.toDate(map['createdAt']),
      updatedAt: Formats.toDate(map['updatedAt']),
    );
  }

  /// Firestore'a yazılacak hâli. `createdAt`/`updatedAt` boşsa sunucu saati
  /// yazılır. Geçersiz bir `expiryMonth` yazılmaya çalışılırsa hata verir.
  /// Metin alanlarının en fazla uzunlukları (firestore.rules ile aynı).
  static void _checkLengths(Map<String, (String?, int)> fields) {
    fields.forEach((field, v) {
      final (value, max) = v;
      if (value != null && value.length > max) {
        throw ArgumentError('$field en fazla $max karakter olabilir');
      }
    });
  }

  Map<String, dynamic> toMap() {
    if (customName.trim().isEmpty) {
      throw ArgumentError('customName boş olamaz');
    }
    _checkLengths({
      'customName': (customName.trim(), 100),
      'officialName': (officialName, 200),
      'barcode': (barcode, 50),
      'activeIngredient': (activeIngredient, 200),
      'purpose': (purpose, 200),
      'dosage': (dosage, 100),
      'visualDescription': (visualDescription, 300),
      'photoPath': (photoPath, 300),
      'note': (note, 1000),
    });
    if (expiryMonth != null && !Formats.isExpiryMonth(expiryMonth)) {
      throw ArgumentError('expiryMonth "YYYY-MM" olmalı: $expiryMonth');
    }
    return {
      'customName': customName.trim(),
      'officialName': officialName,
      'barcode': barcode,
      'activeIngredient': activeIngredient,
      'purpose': purpose,
      'dosage': dosage,
      'mealRelation': mealRelation?.code,
      'colorTag': colorTag?.code,
      'pillShape': pillShape?.code,
      'visualDescription': visualDescription,
      'expiryMonth': expiryMonth,
      'photoPath': photoPath,
      'notifyFamilyOnTaken': notifyFamilyOnTaken,
      'note': note,
      'active': active,
      'createdBy': createdBy,
      'createdAt': Formats.timestampOrServer(createdAt),
      'updatedAt': Formats.timestampOrServer(updatedAt),
    };
  }

  /// Değiştirilmiş bir kopya. Bir alanı **null yapmak** için
  /// ilgili `clear...` bayrağını kullanın (ör. `clearPhotoPath: true`).
  Medication copyWith({
    String? id,
    String? customName,
    String? officialName,
    String? barcode,
    String? activeIngredient,
    String? purpose,
    String? dosage,
    MealRelation? mealRelation,
    ColorTag? colorTag,
    PillShape? pillShape,
    String? visualDescription,
    String? expiryMonth,
    String? photoPath,
    bool? notifyFamilyOnTaken,
    String? note,
    bool? active,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearExpiryMonth = false,
    bool clearPhotoPath = false,
  }) =>
      Medication(
        id: id ?? this.id,
        customName: customName ?? this.customName,
        officialName: officialName ?? this.officialName,
        barcode: barcode ?? this.barcode,
        activeIngredient: activeIngredient ?? this.activeIngredient,
        purpose: purpose ?? this.purpose,
        dosage: dosage ?? this.dosage,
        mealRelation: mealRelation ?? this.mealRelation,
        colorTag: colorTag ?? this.colorTag,
        pillShape: pillShape ?? this.pillShape,
        visualDescription: visualDescription ?? this.visualDescription,
        expiryMonth:
            clearExpiryMonth ? null : (expiryMonth ?? this.expiryMonth),
        photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
        notifyFamilyOnTaken: notifyFamilyOnTaken ?? this.notifyFamilyOnTaken,
        note: note ?? this.note,
        active: active ?? this.active,
        createdBy: createdBy ?? this.createdBy,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
