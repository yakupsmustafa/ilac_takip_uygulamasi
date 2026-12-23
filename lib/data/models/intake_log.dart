import 'enums.dart';
import 'formats.dart';

/// `families/{familyId}/intakeLogs/{scheduleId}_{YYYY-MM-DD}` — alım kaydı
/// (DATA_MODEL.md 3.5).
///
/// Belge kimliği sabittir ([docIdFor]); aynı saatin aynı gün için tek kaydı
/// olur. "Alınmadı" durumu kaydedilmez, [DoseStatus] ile hesaplanır.
class IntakeLog {
  const IntakeLog({
    required this.medicationId,
    required this.scheduleId,
    required this.medicationName,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.status,
    required this.recordedBy,
    required this.source,
    this.takenAt,
  });

  /// "Alınmadı" sayılmak için planlanan saatin üzerinden geçmesi gereken süre.
  static const Duration missedAfter = Duration(minutes: 30);

  /// Belge kimliği: `{scheduleId}_{YYYY-MM-DD}`.
  static String docIdFor(String scheduleId, String scheduledDate) {
    if (scheduleId.isEmpty) throw ArgumentError('scheduleId boş olamaz');
    if (!Formats.isDayKey(scheduledDate)) {
      throw ArgumentError('scheduledDate "YYYY-MM-DD" olmalı: $scheduledDate');
    }
    return '${scheduleId}_$scheduledDate';
  }

  final String medicationId;
  final String scheduleId;

  /// Kayıt anındaki ilaç adı (ilaç sonradan silinse de geçmişte görünür).
  final String medicationName;

  /// `"YYYY-MM-DD"`.
  final String scheduledDate;

  /// `"HH:mm"`.
  final String scheduledTime;
  final IntakeStatus status;

  /// İşaretlendiği an. Yazarken boşsa sunucu saati kullanılır.
  final DateTime? takenAt;
  final String recordedBy;
  final IntakeSource source;

  String get docId => docIdFor(scheduleId, scheduledDate);

  factory IntakeLog.fromMap(Map<String, dynamic> map) => IntakeLog(
        medicationId: (map['medicationId'] as String?) ?? '',
        scheduleId: (map['scheduleId'] as String?) ?? '',
        medicationName: (map['medicationName'] as String?) ?? '',
        scheduledDate: (map['scheduledDate'] as String?) ?? '',
        scheduledTime: (map['scheduledTime'] as String?) ?? '',
        status: IntakeStatus.fromCode(map['status'] as String?) ??
            IntakeStatus.taken,
        takenAt: Formats.toDate(map['takenAt']),
        recordedBy: (map['recordedBy'] as String?) ?? '',
        source:
            IntakeSource.fromCode(map['source'] as String?) ?? IntakeSource.elder,
      );

  Map<String, dynamic> toMap() {
    if (medicationId.isEmpty) throw ArgumentError('medicationId boş olamaz');
    if (!Formats.isTime(scheduledTime)) {
      throw ArgumentError('scheduledTime "HH:mm" olmalı: $scheduledTime');
    }
    if (recordedBy.isEmpty) throw ArgumentError('recordedBy boş olamaz');
    docIdFor(scheduleId, scheduledDate); // kimlik bileşenlerini doğrular
    return {
      'medicationId': medicationId,
      'scheduleId': scheduleId,
      'medicationName': medicationName,
      'scheduledDate': scheduledDate,
      'scheduledTime': scheduledTime,
      'status': status.code,
      'takenAt': Formats.timestampOrServer(takenAt),
      'recordedBy': recordedBy,
      'source': source.code,
    };
  }

  /// Bir dozun ekrandaki durumu.
  ///
  /// [log] o gün ve saat için kayıt (yoksa null), [scheduledAt] planlanan an.
  static DoseStatus statusFor({
    required IntakeLog? log,
    required DateTime scheduledAt,
    DateTime? now,
  }) {
    if (log != null) {
      return log.status == IntakeStatus.taken
          ? DoseStatus.taken
          : DoseStatus.skipped;
    }
    final current = now ?? DateTime.now();
    return current.isAfter(scheduledAt.add(missedAfter))
        ? DoseStatus.missed
        : DoseStatus.pending;
  }
}
