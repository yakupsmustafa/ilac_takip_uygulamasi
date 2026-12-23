import 'formats.dart';

/// `families/{familyId}/healthRecords/{recordId}` — sağlık ölçümü
/// (DATA_MODEL.md 3.7). Hikmet'in `HealthRecord` modelinden; `timestamp`
/// alanının adı `measuredAt` oldu.
class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.measuredAt,
    required this.recordedBy,
    this.systolic,
    this.diastolic,
    this.pulse,
    this.bloodSugar,
    this.note,
  });

  /// Kabul edilen değer aralıkları (firestore.rules ile aynı). Ekranlar
  /// giriş kontrolünde bunları kullanabilir.
  static const (int, int) systolicRange = (50, 300);
  static const (int, int) diastolicRange = (30, 200);
  static const (int, int) pulseRange = (20, 250);
  static const (int, int) bloodSugarRange = (20, 800);
  static const int maxNoteLength = 500;

  static void _checkRange(String label, int? value, (int, int) range) {
    if (value != null && (value < range.$1 || value > range.$2)) {
      throw ArgumentError(
          '$label ${range.$1}–${range.$2} arasında olmalı: $value');
    }
  }

  final String id;
  final DateTime measuredAt;

  /// Büyük tansiyon (mmHg).
  final int? systolic;

  /// Küçük tansiyon (mmHg).
  final int? diastolic;

  /// Nabız (atım/dk).
  final int? pulse;

  /// Kan şekeri (mg/dL).
  final int? bloodSugar;
  final String? note;
  final String recordedBy;

  /// Ölçümün ekrandaki kısa hâli, ör. "120/80 mmHg · Nabız 72".
  String get summary {
    final parts = <String>[
      if (systolic != null && diastolic != null) '$systolic/$diastolic mmHg',
      if (pulse != null) 'Nabız $pulse',
      if (bloodSugar != null) 'Şeker $bloodSugar mg/dL',
    ];
    return parts.join(' · ');
  }

  factory HealthRecord.fromMap(String id, Map<String, dynamic> map) =>
      HealthRecord(
        id: id,
        measuredAt: Formats.toDate(map['measuredAt']) ?? DateTime.now(),
        systolic: (map['systolic'] as num?)?.toInt(),
        diastolic: (map['diastolic'] as num?)?.toInt(),
        pulse: (map['pulse'] as num?)?.toInt(),
        bloodSugar: (map['bloodSugar'] as num?)?.toInt(),
        note: map['note'] as String?,
        recordedBy: (map['recordedBy'] as String?) ?? '',
      );

  Map<String, dynamic> toMap() {
    if (systolic == null &&
        diastolic == null &&
        pulse == null &&
        bloodSugar == null) {
      throw ArgumentError('En az bir ölçüm değeri girilmeli');
    }
    if ((systolic == null) != (diastolic == null)) {
      throw ArgumentError('Tansiyon için büyük ve küçük değer birlikte girilmeli');
    }
    if (systolic != null && systolic! <= diastolic!) {
      throw ArgumentError('Büyük tansiyon küçük tansiyondan büyük olmalı');
    }
    _checkRange('Büyük tansiyon', systolic, systolicRange);
    _checkRange('Küçük tansiyon', diastolic, diastolicRange);
    _checkRange('Nabız', pulse, pulseRange);
    _checkRange('Kan şekeri', bloodSugar, bloodSugarRange);
    if (note != null && note!.length > maxNoteLength) {
      throw ArgumentError('Not en fazla $maxNoteLength karakter olabilir');
    }
    if (recordedBy.isEmpty) throw ArgumentError('recordedBy boş olamaz');
    return {
      'measuredAt': Formats.timestampOrServer(measuredAt),
      if (systolic != null) 'systolic': systolic,
      if (diastolic != null) 'diastolic': diastolic,
      if (pulse != null) 'pulse': pulse,
      if (bloodSugar != null) 'bloodSugar': bloodSugar,
      'note': note,
      'recordedBy': recordedBy,
    };
  }
}
