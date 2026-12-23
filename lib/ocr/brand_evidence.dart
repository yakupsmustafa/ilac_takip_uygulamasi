import '../modules/joud/features/drug_match/turkish_text.dart';

/// Ham metni inceleme ekranında olduğu gibi tutar. Eşleştirme için, kutudaki
/// tek satırlık ekleri komşu marka satırıyla birlikte de değerlendirir.
String brandEvidence(String raw) {
  final lines = raw.split(RegExp(r'[\r\n]+')).map(normalize).toList();
  final text = lines.join(' ');
  final evidence = <String>[];
  final word = RegExp(r'^[a-z]{4,}$');
  const modifiers = {'forte', 'fort', 'plus', 'hot'};
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    // "Gripal enfeksiyonlar" açıklamasını tek başına marka sayma.
    if (line == 'gripal' && text.contains('enfeksiyon')) continue;
    evidence.add(line);
    if (!modifiers.contains(line)) continue;
    for (final step in [-1, 1]) {
      for (
        var j = i + step;
        j >= 0 && j < lines.length && (i - j).abs() <= 3;
        j += step
      ) {
        final part = lines[j];
        if (formWords.contains(part) || RegExp(r'^\d').hasMatch(part)) continue;
        if (word.hasMatch(part) && !modifiers.contains(part)) {
          evidence.add('$part $line');
        }
        break;
      }
    }
  }
  return evidence.join('\n');
}

/// Birebir eşleşme varsa prospektüsteki benzer sözcükleri de önermeyelim.
bool showBrandScore(double score, double best) =>
    score >= 0.8 && best - score <= 0.05;
