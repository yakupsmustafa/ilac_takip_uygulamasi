import 'ocr_distance.dart';
import 'turkish_text.dart';

/// Metin eşleştirmesinden çıkan marka adayı (henüz paket seçilmemiş).
class BrandCandidate {
  const BrandCandidate({
    required this.brandNorm,
    required this.drugId,
    required this.score,
    required this.matchedText,
  });

  final String brandNorm;

  /// Bu markaya ait herhangi bir ürünün kimliği (paket seçimi servis katmanında).
  final int drugId;
  final double score;
  final String matchedText;

  @override
  String toString() =>
      'BrandCandidate($brandNorm, ${score.toStringAsFixed(3)}, "$matchedText")';
}

/// OCR metnini TİTCK marka listesiyle bulanık eşleştirir.
///
/// Saf Dart'tır (veritabanı bilmez); marka listesi dışarıdan verilir.
/// Böylece testlerde sqflite olmadan çalıştırılabilir.
///
/// Algoritma:
/// 1. OCR metni satırlara bölünür ve her satır normalleştirilir.
/// 2. Her satırdan 1-3 kelimelik ardışık parçalar (n-gram) çıkarılır.
///    Sayılar, form kelimeleri (mg, tablet...) ve kutularda sık geçen
///    genel kelimeler (reçete, saklayınız...) aday parça oluşturmaz.
/// 3. Her parça, uzunluğu yakın olan markalarla OCR'ye duyarlı
///    Levenshtein mesafesiyle karşılaştırılır.
/// 4. Her marka için en iyi puan alınır; marka kutunun birden fazla
///    satırında geçiyorsa küçük bir bonus eklenir.
/// 5. Parça tamamen firma adı / etken madde kelimelerinden oluşuyorsa
///    ([contextTokens]) puanı düşürülür: kutudaki "SAĞLIK", "APOTEX" ya da
///    "amilorid" yazısı, aynı/benzer adlı başka bir markayla karışmasın.
class DrugMatcher {
  DrugMatcher(Iterable<({String brandNorm, int drugId})> brands,
      {Iterable<String> contextTokens = const []})
      : _context = contextTokens.toSet() {
    for (final b in brands) {
      if (b.brandNorm.isEmpty) continue;
      final idx = _brands.length;
      _brands.add(b.brandNorm);
      _ids.add(b.drugId);
      _byLength.putIfAbsent(b.brandNorm.length, () => []).add(idx);
      if (b.brandNorm.length <= _shortBrandMaxLen) {
        _shortExact[b.brandNorm] = idx;
      }
      if (!b.brandNorm.contains(' ')) _singleWordBrands.add(b.brandNorm);
    }
  }

  /// Firma/etken madde kelimesinden gelen eşleşmenin puan çarpanı.
  /// Birebir eşleşme bile 0.85'e düşer: kutuda gerçek marka da yazıyorsa
  /// (1.0) o öne geçer; sadece etken madde adlı jenerik ürünse yine "emin"
  /// sayılır (0.85 ≥ 0.80).
  static const double _contextPenalty = 0.85;

  /// OCR hatalı bir genel kelime ("recetee", "kaplii") bu benzerlikte bir
  /// durak kelimesine yakınsa marka adayı sayılmaz.
  static const double _fuzzyStopSim = 0.80;

  final Set<String> _context;
  final Set<String> _singleWordBrands = {};

  /// Bu puanın altındaki adaylar hiç döndürülmez.
  static const double minScore = 0.60;

  /// 3 harf ve daha kısa markalar (PF, SEF...) sadece birebir eşleşir ve
  /// hiçbir zaman "emin" sayılmaz; kısa kelimeler kutuda tesadüfen geçebilir.
  static const int _shortBrandMaxLen = 3;
  static const double _shortBrandScore = 0.70;

  /// Markanın birden fazla satırda görülmesi için bonus (satır başına).
  static const double _repeatBonus = 0.02;
  static const double _maxRepeatBonus = 0.06;

  /// Bonus sayılması için satırdaki eşleşmenin en az bu kadar iyi olması gerekir.
  static const double _repeatThreshold = 0.80;

  static const int _maxNgram = 4; // "TANTUM VERDE DUO FORTE"

  final List<String> _brands = [];
  final List<int> _ids = [];
  final Map<int, List<int>> _byLength = {};
  final Map<String, int> _shortExact = {};

  int get brandCount => _brands.length;

  /// OCR metnindeki en olası [limit] markayı puana göre sıralı döndürür.
  List<BrandCandidate> matchText(String rawText, {int limit = 3}) {
    final best = <int, ({double score, String text})>{};
    final linesSeen = <int, Set<int>>{};

    final lines = rawText.split(RegExp(r'[\r\n]+'));
    for (var li = 0; li < lines.length; li++) {
      for (final gram in _ngrams(lines[li])) {
        _scoreGram(gram, (idx, sim) {
          final cur = best[idx];
          if (cur == null || sim > cur.score) {
            best[idx] = (score: sim, text: gram);
          }
          if (sim >= _repeatThreshold) {
            linesSeen.putIfAbsent(idx, () => <int>{}).add(li);
          }
        });
      }
    }

    final results = <BrandCandidate>[];
    best.forEach((idx, v) {
      var score = v.score;
      final seen = linesSeen[idx]?.length ?? 0;
      if (seen > 1 && _brands[idx].length > _shortBrandMaxLen) {
        final bonus = _repeatBonus * (seen - 1);
        score += bonus > _maxRepeatBonus ? _maxRepeatBonus : bonus;
      }
      if (score > 1) score = 1;
      results.add(BrandCandidate(
        brandNorm: _brands[idx],
        drugId: _ids[idx],
        score: score,
        matchedText: v.text,
      ));
    });

    _preferLongerBrands(results);

    // Puan yüksek olan önce; eşitse uzun marka önce
    // ("parol plus" metinde varsa "parol"dan önce gelsin).
    results.sort((a, b) {
      final c = b.score.compareTo(a.score);
      if (c != 0) return c;
      return b.brandNorm.length.compareTo(a.brandNorm.length);
    });
    return results.take(limit).toList();
  }

  /// Metin daha uzun bir markayı da destekliyorsa kısa olanı geri planda bırakır.
  ///
  /// Örn. OCR "bel0c z0k": "beloc" (0.92) ve "beloc zok" (0.91) ikisi de
  /// eşleşir. Ama "beloc"un eşleştiği parça ("bel0c"), "beloc zok"un
  /// eşleştiği parçanın ("bel0c z0k") içinde geçtiği için kutuda yazan
  /// aslında "Beloc Zok"tur. Puan farkı küçükse uzun marka öne alınır.
  static const double _longerBrandTolerance = 0.10;

  void _preferLongerBrands(List<BrandCandidate> results) {
    for (var i = 0; i < results.length; i++) {
      final short = results[i];
      for (final long in results) {
        if (identical(long, short)) continue;
        if (long.brandNorm.length <= short.brandNorm.length) continue;
        if (long.score < short.score - _longerBrandTolerance) continue;
        if (long.score >= short.score) continue;
        if (!' ${long.matchedText} '.contains(' ${short.matchedText} ')) continue;
        results[i] = BrandCandidate(
          brandNorm: short.brandNorm,
          drugId: short.drugId,
          score: long.score - 0.001,
          matchedText: short.matchedText,
        );
        break;
      }
    }
  }

  bool _isContextGram(String gram) =>
      _context.isNotEmpty && gram.split(' ').every(_context.contains);

  /// Bir parçayı uzunluğu uygun markalarla karşılaştırır.
  void _scoreGram(String gram, void Function(int idx, double sim) onHit0) {
    final factor = _isContextGram(gram) ? _contextPenalty : 1.0;
    void onHit(int idx, double sim) => onHit0(idx, sim * factor);

    final shortIdx = _shortExact[gram];
    if (shortIdx != null) onHit(shortIdx, _shortBrandScore);

    final len = gram.length;
    if (len <= _shortBrandMaxLen) return;

    // sim >= minScore  =>  mesafe <= (1 - minScore) * max(len, bLen)
    // Mesafe en az uzunluk farkı kadar olduğu için uzunluk aralığı sınırlı.
    final lo = (len * minScore).ceil();
    final hi = (len / minScore).floor();
    for (var bLen = lo; bLen <= hi; bLen++) {
      if (bLen <= _shortBrandMaxLen) continue;
      final bucket = _byLength[bLen];
      if (bucket == null) continue;
      final maxLen = len > bLen ? len : bLen;
      final maxDist = (1 - minScore) * maxLen;
      for (final idx in bucket) {
        final d = ocrDistance(gram, _brands[idx], maxDist: maxDist);
        if (d > maxDist) continue;
        onHit(idx, 1 - d / maxLen);
      }
    }
  }

  /// Bir satırdan aday parçaları üretir (sıralı, tekrarsız).
  List<String> _ngrams(String line) {
    final tokens = normalize(line).split(' ');
    final grams = <String>{}; // ekleme sırasını korur
    var run = <String>[];

    void addRun() {
      for (var i = 0; i < run.length; i++) {
        for (var n = 1; n <= _maxNgram && i + n <= run.length; n++) {
          grams.add(run.sublist(i, i + n).join(' '));
        }
      }
    }

    // Sayı / form kelimesi / genel kelime gördüğümüzde diziyi bölüyoruz:
    // marka adı bunların arasından geçmez.
    for (final t in tokens) {
      if (t.isNotEmpty && !_hasLetter.hasMatch(t)) {
        // Rakamla biten markalar: "DEVİT-3" -> "devit 3"
        for (var k = 1; k <= 2 && k <= run.length; k++) {
          grams.add('${run.sublist(run.length - k).join(' ')} $t');
        }
      }
      if (_isBreakToken(t)) {
        addRun();
        run = <String>[];
      } else {
        run.add(t);
      }
    }
    addRun();
    return grams.toList();
  }

  static final RegExp _hasLetter = RegExp(r'[a-z]');

  bool _isBreakToken(String t) {
    if (t.isEmpty) return true;
    if (!_hasLetter.hasMatch(t)) return true; // sadece rakam
    if (formWords.contains(t)) return true;
    if (boxStopWords.contains(t)) return true;
    return _looksLikeStopWord(t);
  }

  /// OCR hatalı genel kelimeler: "recetee" ≈ "recete", "kaplii" ≈ "kapli".
  /// Kelime birebir bir marka adıysa (KAPRIL) durak sayılmaz.
  bool _looksLikeStopWord(String t) {
    if (t.length < 4 || _singleWordBrands.contains(t)) return false;
    for (final w in _fuzzyStopWords) {
      if ((w.length - t.length).abs() > 2) continue;
      final maxLen = w.length > t.length ? w.length : t.length;
      final maxDist = (1 - _fuzzyStopSim) * maxLen;
      final d = ocrDistance(t, w, maxDist: maxDist);
      if (d <= maxDist) return true;
    }
    return false;
  }

  /// Bulanık karşılaştırılacak durak kelimeleri (4+ harf; kısalar çok riskli).
  static final List<String> _fuzzyStopWords = [
    for (final w in {...boxStopWords, ...formWords})
      if (w.length >= 4) w,
  ];

  // ---------------------------------------------------------------------
  // Barkod
  // ---------------------------------------------------------------------

  static final RegExp _digitRun = RegExp(r'\d[\d ]{11,40}\d');
  static final RegExp _gs1Gtin = RegExp(r'01(\d{14})');

  /// OCR metninde geçerli bir EAN-13 barkod arar.
  ///
  /// Desteklenenler:
  /// - Düz 13 hane: "8699508010752" (araya boşluk girmiş olabilir)
  /// - 14 haneli GTIN: "08699508010752"
  /// - Karekod (GS1) metni: "(01)08699508010752(17)280331..." ya da
  ///   parantezsiz "0108699508010752172803..."
  ///
  /// Kontrol hanesi doğrulanır; OCR hatalı okuduysa null döner.
  static String? extractBarcode(String text) {
    final compactGs1 = text.replaceAll(RegExp(r'[()\s]'), '');
    for (final m in _gs1Gtin.allMatches(compactGs1)) {
      final gtin = m.group(1)!;
      if (gtin.startsWith('0') && isValidEan13(gtin.substring(1))) {
        return gtin.substring(1);
      }
    }
    for (final m in _digitRun.allMatches(text)) {
      final digits = m.group(0)!.replaceAll(' ', '');
      for (var i = 0; i + 13 <= digits.length; i++) {
        final cand = digits.substring(i, i + 13);
        if (cand.startsWith('869') && isValidEan13(cand)) return cand;
      }
      if (digits.length == 13 && isValidEan13(digits)) return digits;
      if (digits.length == 14 &&
          digits.startsWith('0') &&
          isValidEan13(digits.substring(1))) {
        return digits.substring(1);
      }
    }
    return null;
  }

  /// EAN-13 kontrol hanesi doğrulaması.
  static bool isValidEan13(String code) {
    if (code.length != 13 || int.tryParse(code) == null) return false;
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final d = code.codeUnitAt(i) - 48;
      sum += i.isEven ? d : d * 3;
    }
    final check = (10 - sum % 10) % 10;
    return check == code.codeUnitAt(12) - 48;
  }
}

/// İlaç kutularında sık geçen ama marka OLMAYAN kelimeler
/// (normalleştirilmiş hâlleriyle). Bunlar aday parça oluşturmaz.
const Set<String> boxStopWords = {
  // reçete / uyarılar
  'recete', 'receteli', 'recetesiz', 'ile', 'satilir', 'satilmaz',
  'kullanma', 'kullanmadan', 'talimati', 'talimatini', 'okuyunuz', 'once',
  'saklayiniz', 'saklayin', 'cocuklarin', 'goremeyecegi', 'erisemeyecegi',
  'ulasamayacagi', 'yerde', 'yerlerde', 'ambalajinda', 'ambalaj', 'kutu',
  'derece', 'altinda', 'altindaki', 'oda', 'sicakliginda', 'isik', 'nem',
  'koruyunuz', 'dikkat', 'uyari', 'doktor', 'eczaci', 'danisiniz',
  // içerik / bilgiler
  'adet', 'her', 'bir', 'icin', 've', 'veya', 'icerir', 'iceriginde',
  'etkin', 'madde', 'maddeler', 'yardimci', 'beseri', 'tibbi', 'urun',
  'urunu', 'ilac', 'ilaci', 'agizdan', 'yoluyla', 'kullanim', 'kullanilir',
  'gunde', 'kez', 'doz', 'dozu',
  // tarih / seri
  'uretim', 'tarihi', 'son', 'skt', 'exp', 'lot', 'seri', 'no', 'sn', 'bn',
  'barkod', 'karekod', 'gtin', 'mfg', 'tarih',
  // firma ekleri (tek harfli "a", "s" yok: "A-FERIN" gibi markaları bölerdi)
  'sanayi', 'san', 'tic', 'ticaret', 'as', 'ltd', 'sti',
  'pharma', 'farma', 'laboratuvar', 'laboratuvarlari', 'saglik',
  'medicine', 'medical', 'pharmaceutical', 'pharmaceuticals', 'healthcare',
  'gmbh', 'inc',
};
