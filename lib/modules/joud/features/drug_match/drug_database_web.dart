import '../../core/models/drug.dart';
import '../../../../ocr/ocr_client.dart';
import 'turkish_text.dart';

/// Web'de aynı SQLite dosyasının salt okunur yerel servis görünümü.
class DrugDatabase {
  DrugDatabase._(this._tokens);

  final List<String> _tokens;
  final _brands = <String, List<Drug>>{};
  final _codes = <String, Drug>{};

  static Future<DrugDatabase> open() async {
    final catalog = await OcrClient.catalog();
    final db = DrugDatabase._((catalog['tokens'] as List).cast<String>());
    for (final row in (catalog['drugs'] as List).cast<Map<String, dynamic>>()) {
      final drug = Drug.fromRow(row);
      (db._brands[row['brand_norm'] as String] ??= []).add(drug);
      if (drug.barcode.isNotEmpty) {
        db._codes.putIfAbsent(drug.barcode, () => drug);
      }
    }
    return db;
  }

  Future<List<({String brandNorm, int drugId})>> allBrands() async => [
    for (final entry in _brands.entries)
      (brandNorm: entry.key, drugId: entry.value.first.id),
  ];

  Future<List<String>> contextTokens() async => _tokens;
  Future<Drug?> findByBarcode(String code) async => _codes[code.trim()];
  Future<List<Drug>> findByBrand(String brand) async =>
      _brands[normalize(brand)] ?? const [];

  Future<List<Drug>> search(String query, {int limit = 20}) async {
    final q = normalize(query);
    if (q.isEmpty) return [];
    final results = <Drug>[];
    for (final entry in _brands.entries) {
      for (final drug in entry.value) {
        if (!drug.suspended &&
            (entry.key.startsWith(q) || normalize(drug.name).contains(q))) {
          results.add(drug);
          break;
        }
      }
    }
    results.sort((a, b) {
      final x = normalize(a.brand), y = normalize(b.brand);
      if (x.startsWith(q) != y.startsWith(q)) return x.startsWith(q) ? -1 : 1;
      return x.length.compareTo(y.length);
    });
    return results.take(limit).toList();
  }
}
