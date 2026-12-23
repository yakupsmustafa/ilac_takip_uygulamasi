import '../../core/models/drug.dart';
import '../../core/models/drug_match.dart';
import 'drug_database.dart' if (dart.library.js_interop) 'drug_database_web.dart';
import 'drug_matcher.dart';
import 'turkish_text.dart';

/// Ekibin kullanacağı ilaç eşleştirme servisi (Joud).
///
/// ```dart
/// final service = await DrugMatchService.create();
///
/// // Yakup'un OCR sonucu:
/// final matches = await service.matchDrug(scan.rawText, barcode: scan.barcode);
/// if (matches.isEmpty) { /* ilaç bulunamadı */ }
/// else if (matches.first.isConfident) { /* doğrudan oku */ }
/// else { /* "Bu ilaç X olabilir" diye onay iste */ }
///
/// // Yaman'ın ilaç ekleme formu (otomatik tamamlama):
/// final drugs = await service.searchDrugs('arve');
/// ```
class DrugMatchService {
  DrugMatchService._(this._db, this._matcher);

  final DrugDatabase _db;
  final DrugMatcher _matcher;

  static DrugMatchService? _instance;

  /// Veritabanını açar ve marka listesini belleğe yükler (tek örnek).
  static Future<DrugMatchService> create() async {
    final existing = _instance;
    if (existing != null) return existing;
    final db = await DrugDatabase.open();
    final matcher = DrugMatcher(await db.allBrands(),
        contextTokens: await db.contextTokens());
    return _instance = DrugMatchService._(db, matcher);
  }

  /// OCR metninden en olası 3 ilacı döndürür (en iyisi başta).
  ///
  /// [barcode]: OCR/karekod okuyucu barkodu ayrıca bulduysa. Verilmezse
  /// metnin içinde de barkod aranır.
  Future<List<DrugMatch>> matchDrug(String rawText,
      {String? barcode, int limit = 3}) async {
    final results = <DrugMatch>[];
    final usedBrands = <String>{};

    // 1) Barkod: kesin eşleşme.
    final code = (barcode != null && DrugMatcher.isValidEan13(barcode.trim()))
        ? barcode.trim()
        : DrugMatcher.extractBarcode(rawText);
    if (code != null) {
      final drug = await _db.findByBarcode(code);
      if (drug != null) {
        results.add(DrugMatch(
            drug: drug, score: 1.0, source: MatchSource.barcode, matchedText: code));
        usedBrands.add(normalize(drug.brand));
      }
    }

    // 2) Metin: bulanık marka eşleştirme.
    final rawTokens = normalize(rawText).split(' ').toSet();
    for (final cand in _matcher.matchText(rawText, limit: limit + 2)) {
      if (results.length >= limit) break;
      if (!usedBrands.add(cand.brandNorm)) continue;
      final packages = await _db.findByBrand(cand.brandNorm);
      if (packages.isEmpty) continue;
      results.add(DrugMatch(
        drug: pickPackage(packages, rawTokens),
        score: cand.score,
        source: MatchSource.text,
        matchedText: cand.matchedText,
      ));
    }
    return results;
  }

  /// İlaç ekleme formu için ada göre arama.
  Future<List<Drug>> searchDrugs(String query, {int limit = 20}) =>
      _db.search(query, limit: limit);

  /// Barkoda göre doğrudan arama.
  Future<Drug?> findByBarcode(String barcode) => _db.findByBarcode(barcode);

  /// Aynı markanın paketleri arasından OCR metnine en uygun olanı seçer.
  ///
  /// Örn. metinde "25 mg" ve "20 adet" geçiyorsa
  /// "ARVELES 25 MG FİLM KAPLI TABLET, 20 ADET" seçilir.
  /// Sayılar (doz, adet) daha değerlidir. Askıdaki ürünler geri plana atılır.
  static Drug pickPackage(List<Drug> packages, Set<String> rawTokens) {
    Drug? best;
    var bestScore = double.negativeInfinity;
    for (final d in packages) {
      final brandTokens = normalize(d.brand).split(' ').toSet();
      var s = 0.0;
      for (final t in normalize(d.name).split(' ').toSet()) {
        if (brandTokens.contains(t) || !rawTokens.contains(t)) continue;
        s += _isNumber(t) ? 2 : 1;
      }
      if (d.suspended) s -= 5;
      if (s > bestScore || (s == bestScore && d.id < best!.id)) {
        best = d;
        bestScore = s;
      }
    }
    return best!;
  }

  static bool _isNumber(String t) => int.tryParse(t) != null;
}
