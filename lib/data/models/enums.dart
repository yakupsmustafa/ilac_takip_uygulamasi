/// DATA_MODEL.md'deki seçenek (enum) alanları.
///
/// Firestore'a her zaman [code] yazılır (küçük harf, Türkçe karaktersiz);
/// ekranda [label] gösterilir. Bilinmeyen veya boş bir kod okunduğunda
/// `fromCode` null döner (ya da zorunlu alanlarda varsayılan değeri).
library;

/// Kullanıcı rolü (`users.role`).
enum UserRole implements CodedEnum {
  family('family', 'Aile üyesi'),
  elder('elder', 'Yaşlı');

  const UserRole(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static UserRole? fromCode(String? code) => _byCode(values, code);
}

/// Aç / tok karnına (`medications.mealRelation`).
enum MealRelation implements CodedEnum {
  ac('ac', 'Aç karnına'),
  tok('tok', 'Tok karnına'),
  farketmez('farketmez', 'Fark etmez');

  const MealRelation(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static MealRelation? fromCode(String? code) => _byCode(values, code);
}

/// Kutu rengi (`medications.colorTag`).
enum ColorTag implements CodedEnum {
  kirmizi('kirmizi', 'Kırmızı'),
  mavi('mavi', 'Mavi'),
  sari('sari', 'Sarı'),
  yesil('yesil', 'Yeşil'),
  beyaz('beyaz', 'Beyaz'),
  mor('mor', 'Mor');

  const ColorTag(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static ColorTag? fromCode(String? code) => _byCode(values, code);
}

/// İlacın biçimi (`medications.pillShape`).
enum PillShape implements CodedEnum {
  yuvarlak('yuvarlak', 'Yuvarlak hap'),
  kapsul('kapsul', 'Kapsül'),
  surup('surup', 'Şurup'),
  damla('damla', 'Damla'),
  diger('diger', 'Diğer');

  const PillShape(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static PillShape? fromCode(String? code) => _byCode(values, code);
}

/// Vakit etiketi (`schedules.timeSlot`).
enum TimeSlot implements CodedEnum {
  sabah('sabah', 'Sabah'),
  ogle('ogle', 'Öğle'),
  aksam('aksam', 'Akşam'),
  gece('gece', 'Gece');

  const TimeSlot(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static TimeSlot? fromCode(String? code) => _byCode(values, code);

  /// DATA_MODEL.md'deki önerilen aralıklara göre saatten vakit bulur:
  /// sabah 05:00–10:59, öğle 11:00–15:59, akşam 16:00–20:59, gece 21:00–04:59.
  static TimeSlot fromHour(int hour) {
    if (hour >= 5 && hour <= 10) return TimeSlot.sabah;
    if (hour >= 11 && hour <= 15) return TimeSlot.ogle;
    if (hour >= 16 && hour <= 20) return TimeSlot.aksam;
    return TimeSlot.gece;
  }
}

/// Alım kaydının durumu (`intakeLogs.status`).
enum IntakeStatus implements CodedEnum {
  taken('taken', 'Alındı'),
  skipped('skipped', 'Atlandı');

  const IntakeStatus(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static IntakeStatus? fromCode(String? code) => _byCode(values, code);
}

/// Alım kaydını kimin işaretlediği (`intakeLogs.source`).
enum IntakeSource implements CodedEnum {
  elder('elder', 'Yaşlı'),
  family('family', 'Aile');

  const IntakeSource(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static IntakeSource? fromCode(String? code) => _byCode(values, code);
}

/// Davet kodunun türü (`inviteCodes.type`).
enum InviteType implements CodedEnum {
  elder('elder', 'Yaşlının telefonu'),
  member('member', 'Yeni aile üyesi');

  const InviteType(this.code, this.label);
  @override
  final String code;
  @override
  final String label;

  static InviteType? fromCode(String? code) => _byCode(values, code);
}

/// Ekranda gösterilecek "durum" (Firestore'a yazılmaz, kayıtlardan hesaplanır).
enum DoseStatus {
  /// Henüz saati gelmemiş veya 30 dakikalık süre dolmamış.
  pending('Bekliyor'),

  /// Alındı olarak işaretlenmiş.
  taken('Alındı'),

  /// Bilerek atlanmış.
  skipped('Atlandı'),

  /// Saatin üzerinden 30 dakika geçmiş ve kayıt yok.
  missed('Alınmadı');

  const DoseStatus(this.label);
  final String label;
}

/// Firestore koduyla saklanan seçenekler için ortak arayüz.
abstract interface class CodedEnum {
  /// Firestore'a yazılan kod.
  String get code;

  /// Ekranda gösterilen Türkçe etiket.
  String get label;
}

T? _byCode<T extends CodedEnum>(List<T> values, String? code) {
  if (code == null) return null;
  for (final v in values) {
    if (v.code == code) return v;
  }
  return null;
}
