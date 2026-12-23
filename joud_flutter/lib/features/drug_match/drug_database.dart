import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/models/drug.dart';
import 'turkish_text.dart';

/// Cihazdaki TİTCK ilaç veritabanı (salt okunur).
///
/// Veritabanı uygulamayla birlikte `assets/db/drugs.db` olarak gelir.
/// İlk açılışta (ya da yeni bir liste sürümü geldiğinde) uygulama
/// klasörüne kopyalanır, sonra oradan okunur.
///
/// Kullanım:
/// ```dart
/// final db = await DrugDatabase.open();
/// final drug = await db.findByBarcode('8699508010752');
/// ```
class DrugDatabase {
  DrugDatabase._(this._db);

  final Database _db;

  static const _assetDb = 'assets/db/drugs.db';
  static const _assetVersion = 'assets/db/drugs_version.txt';
  static const _fileName = 'drugs.db';

  static DrugDatabase? _instance;

  /// Veritabanını açar (gerekirse asset'ten kopyalar). Tek örnek döndürür.
  static Future<DrugDatabase> open() async {
    final existing = _instance;
    if (existing != null) return existing;

    final dir = await getDatabasesPath();
    final path = p.join(dir, _fileName);
    final bundledVersion =
        int.parse((await rootBundle.loadString(_assetVersion)).trim());

    if (await _needsCopy(path, bundledVersion)) {
      await Directory(dir).create(recursive: true);
      final data = await rootBundle.load(_assetDb);
      final bytes =
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await File(path).writeAsBytes(bytes, flush: true);
    }

    final db = await openDatabase(path, readOnly: true);
    return _instance = DrugDatabase._(db);
  }

  /// Cihazdaki kopya yoksa ya da sürümü eskiyse true.
  static Future<bool> _needsCopy(String path, int bundledVersion) async {
    if (!await File(path).exists()) return true;
    try {
      final db = await openDatabase(path, readOnly: true);
      final rows = await db.rawQuery('PRAGMA user_version');
      await db.close();
      final localVersion = rows.first.values.first as int;
      return localVersion != bundledVersion;
    } catch (_) {
      // Bozuk dosya: yeniden kopyala.
      return true;
    }
  }

  /// Toplam ürün sayısı.
  Future<int> count() async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS c FROM drugs');
    return rows.first['c'] as int;
  }

  /// Listenin hangi TİTCK dosyasından üretildiği vb. bilgiler.
  Future<Map<String, String>> meta() async {
    final rows = await _db.query('meta');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  /// Barkoda göre ilaç bulur (barkod %100 kesin eşleşmedir).
  Future<Drug?> findByBarcode(String barcode) async {
    final rows = await _db.query('drugs',
        where: 'barcode = ?', whereArgs: [barcode.trim()], limit: 1);
    return rows.isEmpty ? null : Drug.fromRow(rows.first);
  }

  /// Bir markaya ait tüm paketler (farklı doz/adet).
  Future<List<Drug>> findByBrand(String brand) async {
    final rows = await _db.query('drugs',
        where: 'brand_norm = ?', whereArgs: [normalize(brand)]);
    return rows.map(Drug.fromRow).toList();
  }

  /// Ada göre basit arama (ilaç ekleme formunda otomatik tamamlama için).
  /// Yazılan metinle başlayan markalar önce gelir.
  Future<List<Drug>> search(String query, {int limit = 20}) async {
    final q = normalize(query);
    if (q.isEmpty) return const [];
    final rows = await _db.rawQuery('''
      SELECT * FROM drugs
      WHERE suspended = 0 AND (brand_norm LIKE ? OR name_norm LIKE ?)
      GROUP BY brand_norm
      ORDER BY (brand_norm LIKE ?) DESC, length(brand_norm)
      LIMIT ?
    ''', ['$q%', '%$q%', '$q%', limit]);
    return rows.map(Drug.fromRow).toList();
  }

  /// Eşleştirici için: tüm farklı markaların normalleştirilmiş adları.
  /// (~8.400 marka, belleğe rahatça sığar.)
  Future<List<({String brandNorm, int drugId})>> allBrands() async {
    final rows = await _db.rawQuery(
        'SELECT brand_norm, MIN(id) AS id FROM drugs GROUP BY brand_norm');
    return [
      for (final r in rows)
        (brandNorm: r['brand_norm'] as String, drugId: r['id'] as int),
    ];
  }

  /// Firma adı ve etken madde kelimeleri (eşleştiricide puan düşürmek için).
  Future<List<String>> contextTokens() async {
    final rows = await _db.rawQuery('SELECT token FROM context_tokens');
    return [for (final r in rows) r['token'] as String];
  }

  /// Kimliğe göre ilaç.
  Future<Drug?> byId(int id) async {
    final rows =
        await _db.query('drugs', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : Drug.fromRow(rows.first);
  }
}
