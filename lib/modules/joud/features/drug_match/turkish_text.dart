/// Türkçe metin normalleştirme ve marka adı çıkarma.
///
/// ÖNEMLİ: Buradaki kurallar `tools/turkish_text.py` ile BİREBİR aynı
/// olmalıdır. Veritabanındaki `brand_norm` / `name_norm` sütunları Python
/// tarafında üretilir; OCR metni ise burada normalleştirilir. İkisi farklı
/// davranırsa eşleştirme bozulur. Ortak test vakaları:
/// `tools/normalize_cases.json` (bkz. test/turkish_text_test.dart).
library;

const Map<String, String> _asciiFold = {
  'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u',
  'â': 'a', 'î': 'i', 'û': 'u',
};

final RegExp _nonAlnum = RegExp(r'[^a-z0-9]+');
final RegExp _whitespace = RegExp(r'\s+');
final RegExp _numericOnly = RegExp(r'^[%0-9.,/+\-]+$');
final RegExp _digit = RegExp(r'[0-9]');

/// İki rakam arasında OLMAYAN virgül (paket bilgisi ayırıcısı).
final RegExp _packageComma = RegExp(r'(?<!\d),|,(?!\d)');

/// Marka adından sonra gelen farmasötik form / birim kelimeleri
/// (normalleştirilmiş ASCII hâlleri). Python'daki FORM_WORDS ile aynı.
const Set<String> formWords = {
  'mg', 'mcg', 'g', 'kg', 'ml', 'l', 'iu', 'ui', 'ie', 'unite',
  'tablet', 'tb', 'tabl', 'kapsul', 'kaps', 'kap', 'draje', 'pastil',
  'surup', 'suspansiyon', 'solusyon', 'cozelti', 'emulsiyon', 'eliksir',
  'enjeksiyonluk', 'enjeksiyon', 'infuzyon', 'ampul', 'flakon', 'kartus',
  'krem', 'merhem', 'pomad', 'jel', 'losyon', 'sampuan', 'sprey', 'damla',
  'toz', 'granul', 'saset', 'efervesan', 'film', 'kapli', 'cigneme',
  'supozituvar', 'fitil', 'ovul', 'vajinal', 'rektal', 'oral', 'nazal',
  'inhaler', 'inhalasyon', 'aerosol', 'transdermal', 'flaster',
  'iv', 'im', 'sc', 'retard', 'sr', 'xr', 'cr', 'mr', 'er', 'od', 'dt',
  'agizda', 'dagilan', 'uzatilmis', 'salimli', 'kontrollu', 'degistirilmis',
  'cozeltisi', 'solusyonu', 'suspansiyonu', 'iceren', 'infuzyonluk',
  'setli', 'setsiz', 'sert', 'yumusak', 'enterik', 'lak', 'pellet',
  'centikli', 'gargara', 'goz', 'kulak', 'suppozituar', 'sase', 'poset',
};

/// Türkçe kurallarına göre küçük harf (I -> ı, İ -> i).
///
/// Dart'ın `toLowerCase()` fonksiyonu dil bilmez: "I" harfini "i" yapar
/// ve "İ" harfini "i̇" (i + birleşik nokta) yapar. Bu yüzden önce bu iki
/// harfi elle çeviriyoruz.
String trLower(String text) =>
    text.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// Eşleştirme için metni normalleştirir:
/// Türkçe küçük harf -> ASCII'ye indirme -> harf/rakam dışını boşluk yap ->
/// fazla boşlukları temizle.
String normalize(String text) {
  if (text.isEmpty) return '';
  final lower = trLower(text);
  final buf = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    buf.write(_asciiFold[ch] ?? ch);
  }
  return buf
      .toString()
      .replaceAll(_nonAlnum, ' ')
      .trim()
      .split(_whitespace)
      .where((t) => t.isNotEmpty)
      .join(' ');
}

/// Ürün adından marka adını çıkarır.
///
/// "ONADRON 0.75 MG TABLET, 100 TABLET"   -> "ONADRON"
/// "AUGMENTIN BID 1000 MG FILM TABLET"     -> "AUGMENTIN BID"
/// "% 0,4 LIDODEKS %5 DEKSTROZ ..."        -> "LIDODEKS"
/// "CALCIMAX-D3 1000 MG EFERVESAN TABLET"  -> "CALCIMAX-D3"
String extractBrand(String productName) {
  if (productName.isEmpty) return '';
  final head = productName.split(_packageComma).first;
  final tokens = head.trim().split(_whitespace).where((t) => t.isNotEmpty);

  final brandTokens = <String>[];
  for (final tok in tokens) {
    final norm = normalize(tok);
    final hasDigit = _digit.hasMatch(tok);
    final isPct = tok.startsWith('%');
    if (brandTokens.isEmpty) {
      if (_numericOnly.hasMatch(tok) || norm.isEmpty) continue;
      if (formWords.contains(norm)) continue;
    } else {
      if (hasDigit || isPct || tok.startsWith('(') || norm.isEmpty) break;
      if (formWords.contains(norm)) break;
    }
    brandTokens.add(tok);
  }
  return brandTokens.join(' ').trim();
}
