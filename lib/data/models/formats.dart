import 'package:cloud_firestore/cloud_firestore.dart';

/// DATA_MODEL.md bölüm 1'deki biçim kuralları için yardımcılar:
/// takvim günü `"YYYY-MM-DD"`, saat `"HH:mm"`, son kullanma ayı `"YYYY-MM"`.
class Formats {
  Formats._();

  static final RegExp _dayKey = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final RegExp _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
  static final RegExp _expiry = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');
  static final RegExp _expiryDisplay = RegExp(r'^(0?[1-9]|1[0-2])/(\d{4})$');

  // ---------------------------------------------------------------- Gün

  /// `DateTime` → `"YYYY-MM-DD"` (yerel saate göre).
  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${_two(date.month)}-${_two(date.day)}';

  /// `"YYYY-MM-DD"` → yerel gece yarısı. Geçersizse `FormatException`.
  static DateTime parseDayKey(String value) {
    if (!_dayKey.hasMatch(value)) {
      throw FormatException('Gün "YYYY-MM-DD" biçiminde olmalı', value);
    }
    final parts = value.split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    if (date.month != parts[1] || date.day != parts[2]) {
      throw FormatException('Geçersiz gün', value);
    }
    return date;
  }

  static bool isDayKey(String? value) {
    if (value == null) return false;
    try {
      parseDayKey(value);
      return true;
    } on FormatException {
      return false;
    }
  }

  // --------------------------------------------------------------- Saat

  static bool isTime(String? value) => value != null && _time.hasMatch(value);

  /// Saat ve dakikadan `"HH:mm"`.
  static String time(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw RangeError('Saat 0-23, dakika 0-59 olmalı ($hour:$minute)');
    }
    return '${_two(hour)}:${_two(minute)}';
  }

  /// `"HH:mm"` → (saat, dakika). Geçersizse `FormatException`.
  static (int hour, int minute) parseTime(String value) {
    if (!isTime(value)) {
      throw FormatException('Saat "HH:mm" biçiminde olmalı', value);
    }
    final parts = value.split(':');
    return (int.parse(parts[0]), int.parse(parts[1]));
  }

  /// Belirli bir günün belirli saatini yerel `DateTime` olarak verir.
  static DateTime atTime(DateTime day, String time) {
    final (h, m) = parseTime(time);
    return DateTime(day.year, day.month, day.day, h, m);
  }

  // ------------------------------------------------- Son kullanma ayı

  static bool isExpiryMonth(String? value) =>
      value != null && _expiry.hasMatch(value);

  /// Ekrandaki `"MM/YYYY"` (ör. Yaman'ın formu) → saklanan `"YYYY-MM"`.
  /// Zaten `"YYYY-MM"` ise olduğu gibi döner. Geçersizse null.
  static String? expiryFromDisplay(String? value) {
    if (value == null) return null;
    final v = value.trim();
    if (isExpiryMonth(v)) return v;
    final m = _expiryDisplay.firstMatch(v);
    if (m == null) return null;
    return '${m.group(2)}-${_two(int.parse(m.group(1)!))}';
  }

  /// Saklanan `"YYYY-MM"` → ekrandaki `"MM/YYYY"`.
  static String expiryToDisplay(String expiryMonth) {
    if (!isExpiryMonth(expiryMonth)) {
      throw FormatException('Son kullanma ayı "YYYY-MM" olmalı', expiryMonth);
    }
    final parts = expiryMonth.split('-');
    return '${parts[1]}/${parts[0]}';
  }

  /// `DateTime` → o ayın `"YYYY-MM"` değeri (ör. Hikmet'in modeli).
  static String expiryFromDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}';

  /// Son kullanma ayı geçti mi? İlaç, yazılı ayın **sonuna kadar** geçerlidir.
  static bool isExpired(String expiryMonth, {DateTime? now}) {
    final parts = expiryMonth.split('-').map(int.parse).toList();
    final firstDayAfter = DateTime(parts[0], parts[1] + 1, 1);
    return !(now ?? DateTime.now()).isBefore(firstDayAfter);
  }

  // ------------------------------------------------------- Timestamp

  /// Firestore'dan gelen değeri `DateTime`'a çevirir
  /// (`Timestamp`, `DateTime` veya null kabul eder).
  static DateTime? toDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    throw FormatException('Tarih alanı Timestamp olmalı', value.toString());
  }

  /// `DateTime` → `Timestamp`; null ise sunucu saati
  /// (`FieldValue.serverTimestamp()`) yazılır.
  static Object timestampOrServer(DateTime? date) =>
      date == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(date);

  /// `DateTime?` → `Timestamp?` (null kalır).
  static Timestamp? timestampOrNull(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);

  static String _two(int n) => n.toString().padLeft(2, '0');
}
