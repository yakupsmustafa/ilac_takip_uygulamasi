// Yerel OCR toplu testi. JSON dosyalarını sunucuya göndermeden Dart'ta değerlendirir.
import 'dart:convert';
import 'dart:io';

import '../lib/ocr/brand_evidence.dart';

import '../lib/modules/joud/features/drug_match/drug_matcher.dart';
import '../lib/modules/joud/core/models/drug_match.dart';

Future<void> main() async {
  final http = HttpClient();
  try {
    final request = await http.getUrl(
      Uri.parse('http://127.0.0.1:8765/catalog'),
    );
    final response = await request.close();
    final data = jsonDecode(await utf8.decoder.bind(response).join());
    final brands = <String, int>{};
    final active = <String>{};
    for (final drug in data['drugs']) {
      final name = drug['brand_norm'] as String;
      brands.putIfAbsent(name, () => drug['id'] as int);
      if (drug['suspended'] == 0) active.add(name);
    }
    final matcher = DrugMatcher([
      for (final item in brands.entries)
        (brandNorm: item.key, drugId: item.value),
    ], contextTokens: (data['tokens'] as List).cast<String>());
    final files =
        Directory('ocr_python/images')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final row = jsonDecode(file.readAsStringSync());
      final text = row['ham_metin'];
      if (text is! String) continue;
      final matches = matcher.matchText(brandEvidence(text));
      final candidates = matches.where(
        (c) =>
            showBrandScore(c.score, matches.first.score) &&
            c.score >= DrugMatch.confidentScore &&
            active.contains(c.brandNorm),
      );
      final id = file.uri.pathSegments.last.split('.').first;
      final date = row['tarih_kaynagi'] == 'anahtar'
          ? row['son_kullanma_tarihi']
          : null;
      print(
        [
          id,
          candidates
              .map((c) => '${c.brandNorm} (${c.score.toStringAsFixed(2)})')
              .join(', '),
          date ?? '-',
        ].join(' | '),
      );
    }
  } finally {
    http.close(force: true);
  }
}
