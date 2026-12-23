/// Yaşlı İlaç Modeli
/// İlaç karışıklığını, görme zayıflığını ve son kullanma tarihi riskini önlemek için
/// görsel tanımlamalar, vakit grupları ve aile bilgilendirme özellikleri içerir.
class MedicationReminder {
  final String id;
  final String name;               // İlaç Adı (örn: Sabah Tansiyon İlacı)
  final String purpose;            // Ne İçin (örn: Kalp ve Tansiyon için)
  final String dosage;             // Doz (örn: 1 Tablet)
  final int hour;                  // 0-23
  final int minute;                // 0-59
  final String timeSlot;           // Sabah, Öğle, Akşam, Gece
  final String mealRelation;       // Aç karnına, Tok karnına
  final String colorTag;           // Kırmızı, Mavi, Sarı, Yeşil, Beyaz
  final String pillShape;          // Yuvarlak hap, Kapsül, Şurup, Damla
  final String visualDescription;  // Örn: "Kırmızı kutudaki beyaz yuvarlak hap"
  final DateTime? expiryDate;      // Son Kullanma Tarihi
  final String? doseStatus;
  final bool isTaken;              // Alındı mı?
  final DateTime? takenAt;         // Hangi saatte alındı?
  final bool notifyFamilyOnTaken;  // Alındığında aileye SMS ile haber verilsin mi?
  final String? note;

  const MedicationReminder({
    required this.id,
    required this.name,
    this.purpose = 'Genel Sağlık',
    required this.dosage,
    required this.hour,
    required this.minute,
    this.timeSlot = 'Sabah',
    this.mealRelation = 'Tok karnına',
    this.colorTag = 'Kırmızı',
    this.pillShape = 'Yuvarlak Tablet',
    this.visualDescription = 'Kutudaki beyaz hap',
    this.expiryDate,
    this.doseStatus,
    this.isTaken = false,
    this.takenAt,
    this.notifyFamilyOnTaken = true,
    this.note,
  });

  String get effectiveStatus =>
      doseStatus ?? (isTaken ? 'taken' : 'pending');

  bool get isPending => effectiveStatus == 'pending';
  bool get isSkipped => effectiveStatus == 'skipped';
  bool get isMissed => effectiveStatus == 'missed';

  String get statusLabel {
    switch (effectiveStatus) {
      case 'taken':
        return 'Alındı';
      case 'skipped':
        return 'Atlandı';
      case 'missed':
        return 'Gecikti';
      default:
        return 'Bekliyor';
    }
  }

  String get formattedTime {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Son kullanma tarihi geçmiş mi?
  bool get isExpired {
    if (expiryDate == null) return false;
    final now = DateTime.now();
    return expiryDate!.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// Son kullanma tarihi yaklaşıyor mu? (Önümüzdeki 30 gün içinde)
  bool get isExpiringSoon {
    if (expiryDate == null || isExpired) return false;
    final now = DateTime.now();
    final difference = expiryDate!.difference(now).inDays;
    return difference <= 30 && difference >= 0;
  }

  /// Aileye gönderilecek otomatik hazır SMS metni
  String get familyNotificationMessage {
    final timeStr = formattedTime;
    return 'Merhaba, $name ($purpose) ilacımı saat $timeStr itibarıyla aldım. Bilginize.';
  }

  static bool _provided(String value) =>
      value.trim().isNotEmpty && value.trim() != 'Belirtilmedi';

  bool get hasPurpose => _provided(purpose);

  String get details => [
    if (_provided(visualDescription)) 'Görünüm: $visualDescription',
    if (_provided(dosage)) 'Doz: $dosage',
    if (_provided(mealRelation)) mealRelation,
  ].join('. ');

  /// TalkBack ve TTS için anlaşılır sesli açıklama metni
  String get spokenDescription {
    final expiryWarning = isExpired
        ? 'DİKKAT: Bu ilacın son kullanma tarihi geçmiştir! Asla içmeyiniz.'
        : '';
    return [
      '$name.',
      if (isExpired) expiryWarning,
      'Hatırlatma saati: $formattedTime. $statusLabel.',
      if (hasPurpose) '$purpose.',
      if (details.isNotEmpty) '$details.',
      if (note != null && _provided(note!)) 'Not: $note',
    ].join(' ');
  }

  MedicationReminder copyWith({
    String? id,
    String? name,
    String? purpose,
    String? dosage,
    int? hour,
    int? minute,
    String? timeSlot,
    String? mealRelation,
    String? colorTag,
    String? pillShape,
    String? visualDescription,
    DateTime? expiryDate,
    String? doseStatus,
    bool? isTaken,
    DateTime? takenAt,
    bool? notifyFamilyOnTaken,
    String? note,
  }) {
    return MedicationReminder(
      id: id ?? this.id,
      name: name ?? this.name,
      purpose: purpose ?? this.purpose,
      dosage: dosage ?? this.dosage,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      timeSlot: timeSlot ?? this.timeSlot,
      mealRelation: mealRelation ?? this.mealRelation,
      colorTag: colorTag ?? this.colorTag,
      pillShape: pillShape ?? this.pillShape,
      visualDescription: visualDescription ?? this.visualDescription,
      expiryDate: expiryDate ?? this.expiryDate,
      doseStatus: doseStatus ?? (isTaken == null ? this.doseStatus : (isTaken ? 'taken' : 'pending')),
      isTaken: isTaken ?? this.isTaken,
      takenAt: takenAt ?? this.takenAt,
      notifyFamilyOnTaken: notifyFamilyOnTaken ?? this.notifyFamilyOnTaken,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'purpose': purpose,
      'dosage': dosage,
      'hour': hour,
      'minute': minute,
      'timeSlot': timeSlot,
      'mealRelation': mealRelation,
      'colorTag': colorTag,
      'pillShape': pillShape,
      'visualDescription': visualDescription,
      'expiryDate': expiryDate?.toIso8601String(),
      'doseStatus': doseStatus,
      'isTaken': isTaken,
      'takenAt': takenAt?.toIso8601String(),
      'notifyFamilyOnTaken': notifyFamilyOnTaken,
      'note': note,
    };
  }

  factory MedicationReminder.fromJson(Map<String, dynamic> json) {
    return MedicationReminder(
      id: json['id'] as String,
      name: json['name'] as String,
      purpose: json['purpose'] as String? ?? 'Genel Sağlık',
      dosage: json['dosage'] as String? ?? '1 Tablet',
      hour: json['hour'] as int,
      minute: json['minute'] as int,
      timeSlot: json['timeSlot'] as String? ?? 'Sabah',
      mealRelation: json['mealRelation'] as String? ?? 'Tok karnına',
      colorTag: json['colorTag'] as String? ?? 'Kırmızı',
      pillShape: json['pillShape'] as String? ?? 'Yuvarlak Tablet',
      visualDescription: json['visualDescription'] as String? ?? 'Kutudaki beyaz hap',
      expiryDate: json['expiryDate'] != null ? DateTime.parse(json['expiryDate'] as String) : null,
      doseStatus: json['doseStatus'] as String?,
      isTaken: json['isTaken'] as bool? ?? false,
      takenAt: json['takenAt'] != null ? DateTime.parse(json['takenAt'] as String) : null,
      notifyFamilyOnTaken: json['notifyFamilyOnTaken'] as bool? ?? true,
      note: json['note'] as String?,
    );
  }
}
