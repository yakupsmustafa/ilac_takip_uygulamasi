import 'dart:typed_data';

/// OCR'ye duyarlı Levenshtein mesafesi.
///
/// Normal Levenshtein'dan farkı: OCR'nin sık karıştırdığı karakter
/// çiftlerinin (0↔o, 1↔l, 5↔s ...) yer değiştirmesi 1 değil
/// [confusableCost] kadar sayılır. Böylece "par0l" ile "parol" neredeyse
/// aynı kabul edilir.
///
/// Metinler önceden `normalize()` ile küçük harf ASCII'ye çevrilmiş olmalıdır.
const double confusableCost = 0.4;

// OCR'nin sık karıştırdığı karakter çiftleri (normalleştirilmiş metinde).
const List<String> _confusablePairs = [
  '0o', '1l', '1i', 'li', '5s', '8b', '2z', '6g', '9g', '4a', '7t',
  'uv', 'ce', 'oc', 'nh', 'il',
];

final Set<int> _confusable = {
  for (final p in _confusablePairs) ...[
    p.codeUnitAt(0) << 8 | p.codeUnitAt(1),
    p.codeUnitAt(1) << 8 | p.codeUnitAt(0),
  ],
};

double _subCost(int a, int b) {
  if (a == b) return 0;
  return _confusable.contains(a << 8 | b) ? confusableCost : 1;
}

/// [a] ile [b] arasındaki ağırlıklı düzenleme mesafesi.
///
/// Mesafe [maxDist] değerini kesin olarak aşacaksa hesaplamayı erken
/// keser ve `double.infinity` döndürür (binlerce markayla karşılaştırırken
/// hız için önemli).
double ocrDistance(String a, String b, {double maxDist = double.infinity}) {
  final n = a.length;
  final m = b.length;
  if ((n - m).abs() > maxDist) return double.infinity;
  if (n == 0) return m.toDouble();
  if (m == 0) return n.toDouble();

  var prev = Float64List(m + 1);
  var cur = Float64List(m + 1);
  for (var j = 0; j <= m; j++) {
    prev[j] = j.toDouble();
  }

  for (var i = 1; i <= n; i++) {
    cur[0] = i.toDouble();
    var rowMin = cur[0];
    final ca = a.codeUnitAt(i - 1);
    for (var j = 1; j <= m; j++) {
      final sub = prev[j - 1] + _subCost(ca, b.codeUnitAt(j - 1));
      final del = prev[j] + 1;
      final ins = cur[j - 1] + 1;
      var v = sub < del ? sub : del;
      if (ins < v) v = ins;
      cur[j] = v;
      if (v < rowMin) rowMin = v;
    }
    if (rowMin > maxDist) return double.infinity;
    final tmp = prev;
    prev = cur;
    cur = tmp;
  }
  return prev[m];
}

/// 0.0 – 1.0 arası benzerlik: 1 - mesafe / uzun olanın uzunluğu.
double ocrSimilarity(String a, String b) {
  final maxLen = a.length > b.length ? a.length : b.length;
  if (maxLen == 0) return 1;
  final d = ocrDistance(a, b);
  return d >= maxLen ? 0 : 1 - d / maxLen;
}
