import 'enums.dart';
import 'formats.dart';

/// `families/{familyId}/schedules/{scheduleId}` — ilaç saati
/// (DATA_MODEL.md 3.4). Her saat ayrı belgedir: günde iki kez alınan
/// ilacın iki `MedicationSchedule` kaydı olur.
class MedicationSchedule {
  const MedicationSchedule({
    required this.id,
    required this.medicationId,
    required this.time,
    required this.timeSlot,
    required this.startDate,
    this.daysOfWeek = const [],
    this.endDate,
    this.active = true,
    this.createdAt,
  });

  /// Saatten vakti otomatik bulan kolay kurucu.
  factory MedicationSchedule.create({
    required String medicationId,
    required String time,
    DateTime? startDate,
    List<int> daysOfWeek = const [],
    String? endDate,
  }) {
    final (hour, _) = Formats.parseTime(time);
    return MedicationSchedule(
      id: '',
      medicationId: medicationId,
      time: time,
      timeSlot: TimeSlot.fromHour(hour),
      startDate: Formats.dayKey(startDate ?? DateTime.now()),
      daysOfWeek: daysOfWeek,
      endDate: endDate,
    );
  }

  /// Yeni (henüz kaydedilmemiş) kayıtlarda boş string.
  final String id;
  final String medicationId;

  /// `"HH:mm"`.
  final String time;
  final TimeSlot timeSlot;

  /// 1 = Pazartesi … 7 = Pazar. Boş liste = her gün.
  final List<int> daysOfWeek;

  /// `"YYYY-MM-DD"`.
  final String startDate;

  /// `"YYYY-MM-DD"`, süresizse null.
  final String? endDate;
  final bool active;
  final DateTime? createdAt;

  int get hour => Formats.parseTime(time).$1;
  int get minute => Formats.parseTime(time).$2;

  /// Bu saat verilen günde geçerli mi? (aktiflik, tarih aralığı, haftanın günü)
  bool isDueOn(DateTime day) {
    if (!active) return false;
    final key = Formats.dayKey(day);
    if (key.compareTo(startDate) < 0) return false;
    if (endDate != null && key.compareTo(endDate!) > 0) return false;
    return daysOfWeek.isEmpty || daysOfWeek.contains(day.weekday);
  }

  /// Verilen günde bu dozun planlanan anı.
  DateTime scheduledAt(DateTime day) => Formats.atTime(day, time);

  factory MedicationSchedule.fromMap(String id, Map<String, dynamic> map) {
    final time = (map['time'] as String?) ?? '00:00';
    final hour = Formats.isTime(time) ? Formats.parseTime(time).$1 : 0;
    return MedicationSchedule(
      id: id,
      medicationId: (map['medicationId'] as String?) ?? '',
      time: Formats.isTime(time) ? time : '00:00',
      timeSlot: TimeSlot.fromCode(map['timeSlot'] as String?) ??
          TimeSlot.fromHour(hour),
      daysOfWeek: List<int>.from(map['daysOfWeek'] as List? ?? const []),
      startDate: (map['startDate'] as String?) ?? Formats.dayKey(DateTime.now()),
      endDate: map['endDate'] as String?,
      active: (map['active'] as bool?) ?? true,
      createdAt: Formats.toDate(map['createdAt']),
    );
  }

  /// Firestore'a yazılacak hâli. Biçim hatalarında `ArgumentError` verir.
  Map<String, dynamic> toMap() {
    if (medicationId.isEmpty) throw ArgumentError('medicationId boş olamaz');
    if (!Formats.isTime(time)) throw ArgumentError('time "HH:mm" olmalı: $time');
    if (!Formats.isDayKey(startDate)) {
      throw ArgumentError('startDate "YYYY-MM-DD" olmalı: $startDate');
    }
    if (endDate != null && !Formats.isDayKey(endDate)) {
      throw ArgumentError('endDate "YYYY-MM-DD" olmalı: $endDate');
    }
    if (daysOfWeek.any((d) => d < 1 || d > 7)) {
      throw ArgumentError('daysOfWeek 1-7 arasında olmalı: $daysOfWeek');
    }
    return {
      'medicationId': medicationId,
      'time': time,
      'timeSlot': timeSlot.code,
      'daysOfWeek': [...daysOfWeek]..sort(),
      'startDate': startDate,
      'endDate': endDate,
      'active': active,
      'createdAt': Formats.timestampOrServer(createdAt),
    };
  }

  MedicationSchedule copyWith({
    String? id,
    String? medicationId,
    String? time,
    TimeSlot? timeSlot,
    List<int>? daysOfWeek,
    String? startDate,
    String? endDate,
    bool? active,
    DateTime? createdAt,
    bool clearEndDate = false,
  }) =>
      MedicationSchedule(
        id: id ?? this.id,
        medicationId: medicationId ?? this.medicationId,
        time: time ?? this.time,
        timeSlot: timeSlot ?? this.timeSlot,
        daysOfWeek: daysOfWeek ?? this.daysOfWeek,
        startDate: startDate ?? this.startDate,
        endDate: clearEndDate ? null : (endDate ?? this.endDate),
        active: active ?? this.active,
        createdAt: createdAt ?? this.createdAt,
      );
}
