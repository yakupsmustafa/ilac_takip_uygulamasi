import 'drug.dart';

/// Eşleştirmenin nereden geldiği.
enum MatchSource {
  /// Barkod/karekod okundu: kesin eşleşme.
  barcode,

  /// OCR metninden bulanık eşleştirme: emin olmayabilir.
  text,
}

/// `matchDrug()` sonucundaki tek bir aday.
///
/// Ekip için kullanım kuralı:
/// - `isConfident == true`  → ilaç adı doğrudan sesli okunabilir.
/// - `isConfident == false` → kullanıcıya "Bu ilaç X olabilir, kontrol edin"
///   denmeli ve onay istenmelidir (proje teklif formundaki risk önlemi).
class DrugMatch {
  const DrugMatch({
    required this.drug,
    required this.score,
    required this.source,
    required this.matchedText,
  });

  /// Emin sayılmak için gereken en düşük puan.
  /// Doğruluk testinden (tools/eval_accuracy.py) sonra ayarlanacak.
  static const double confidentScore = 0.80;

  final Drug drug;

  /// 0.0 – 1.0 arası benzerlik puanı (barkodda her zaman 1.0).
  final double score;

  final MatchSource source;

  /// OCR metninde eşleşen parça (hata ayıklama ve doğruluk testi için).
  final String matchedText;

  bool get isConfident => score >= confidentScore;

  @override
  String toString() =>
      'DrugMatch(${drug.brand}, ${score.toStringAsFixed(2)}, ${source.name}, "$matchedText")';
}
