
import 'medication_model.dart' as yaman;
import 'data/models/medication.dart' as tuana;

/// Yaman'ın arayüz modeli ile Tuana'nın Firestore modeli
/// arasında veri dönüşümü sağlar.
class MedicationAdapter {
  /// Yaman'ın ilaç modelini Tuana'nın modeline dönüştürür.
  static tuana.Medication toFirebase(yaman.Medication med) {
    return tuana.Medication(
      id: med.id,
      customName: med.customName,
      officialName: med.officialName.isEmpty
          ? null
          : med.officialName,
      note: med.usageNote,
      expiryMonth: _toExpiryMonth(med.expiryDate),
    );
  }

  /// Tuana'nın ilaç modelini Yaman'ın arayüz modeline dönüştürür.
  ///
  /// İlaç saatleri ve günlük alınma durumu ayrı koleksiyonlardan
  /// geleceği için dışarıdan sağlanır.
  static yaman.Medication toYaman(
    tuana.Medication med, {
    List<String> times = const [],
    String? imageBase64,
    bool isTakenToday = false,
    List<yaman.UsageLog> history = const [],
  }) {
    return yaman.Medication(
      id: med.id,
      customName: med.customName,
      officialName: med.officialName ?? '',
      usageNote: med.note ?? '',
      times: times,
      imageBase64: imageBase64,
      expiryDate: med.expiryDisplay ?? '',
      isTakenToday: isTakenToday,
      history: history,
    );
  }

  /// MM/YYYY biçimini YYYY-MM biçimine dönüştürür.
  static String? _toExpiryMonth(String value) {
    final match = RegExp(
      r'^(\d{2})/(\d{4})$',
    ).firstMatch(value.trim());

    if (match == null) return null;

    final month = int.tryParse(match.group(1)!);
    final year = int.tryParse(match.group(2)!);

    if (month == null || year == null) return null;
    if (month < 1 || month > 12) return null;

    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
  }
}
