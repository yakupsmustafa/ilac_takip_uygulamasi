/// TİTCK ruhsatlı ürünler listesindeki tek bir ilaç (paket).
///
/// Bu model ekipte ortak kullanılır:
/// - Joud: eşleştirme sonucunda döndürür
/// - Yaman: ilaç kartı / ekleme formunda gösterir
/// - Tuana: `medications` koleksiyonuna kaydeder (barcode, name, activeIngredient)
class Drug {
  const Drug({
    required this.id,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.activeIngredient,
    required this.atcCode,
    required this.company,
    required this.suspended,
  });

  final int id;

  /// 13 haneli karekod/barkod numarası (boş olabilir).
  final String barcode;

  /// Orijinal tam ürün adı, örn. "ARVELES 25 MG FİLM KAPLI TABLET, 20 ADET".
  final String name;

  /// Marka adı, örn. "ARVELES". Sesli okumada bu kullanılır.
  final String brand;

  /// Etken madde, örn. "deksketoprofen trometamol".
  final String activeIngredient;

  final String atcCode;

  /// Ruhsat sahibi firma.
  final String company;

  /// Ruhsatı askıda mı? (TİTCK listesinde 1-3 değerleri)
  final bool suspended;

  factory Drug.fromRow(Map<String, Object?> row) => Drug(
        id: row['id'] as int,
        barcode: (row['barcode'] as String?) ?? '',
        name: row['name'] as String,
        brand: row['brand'] as String,
        activeIngredient: (row['active_ingredient'] as String?) ?? '',
        atcCode: (row['atc_code'] as String?) ?? '',
        company: (row['company'] as String?) ?? '',
        suspended: ((row['suspended'] as int?) ?? 0) != 0,
      );

  @override
  String toString() => 'Drug($brand | $name | $barcode)';
}
