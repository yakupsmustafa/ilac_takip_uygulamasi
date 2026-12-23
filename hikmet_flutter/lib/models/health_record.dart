/// Tansiyon, Nabız ve Kan Şekeri Ölçüm Kaydı Modeli
class HealthRecord {
  final String id;
  final DateTime timestamp;
  final int systolic;       // Büyük Tansiyon (mmHg, örn: 120)
  final int diastolic;      // Küçük Tansiyon (mmHg, örn: 80)
  final int pulse;          // Nabız (atım/dk, örn: 72)
  final int? bloodSugar;    // Kan Şekeri (mg/dL, opsiyonel)
  final String? note;       // Not (örn: Sabah aç karna)

  const HealthRecord({
    required this.id,
    required this.timestamp,
    required this.systolic,
    required this.diastolic,
    required this.pulse,
    this.bloodSugar,
    this.note,
  });

  /// Tansiyon Durumunu Değerlendir (Yaşlılar için net sözel ifade)
  String get bloodPressureStatus {
    if (systolic >= 140 || diastolic >= 90) {
      return 'Yüksek Tansiyon';
    } else if (systolic < 90 || diastolic < 60) {
      return 'Düşük Tansiyon';
    } else {
      return 'Normal Tansiyon';
    }
  }

  bool get isNormal => systolic < 140 && systolic >= 90 && diastolic < 90 && diastolic >= 60;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'systolic': systolic,
      'diastolic': diastolic,
      'pulse': pulse,
      'bloodSugar': bloodSugar,
      'note': note,
    };
  }

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      systolic: json['systolic'] as int,
      diastolic: json['diastolic'] as int,
      pulse: json['pulse'] as int,
      bloodSugar: json['bloodSugar'] as int?,
      note: json['note'] as String?,
    );
  }
}

