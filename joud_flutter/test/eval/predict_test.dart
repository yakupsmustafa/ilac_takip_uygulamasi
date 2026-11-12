// Doğruluk testi için tahmin üretici (Joud).
//
// Bu dosya normal `flutter test` sırasında ATLANIR. Sadece
// `python tools/eval_accuracy.py` tarafından EVAL_CASES ve EVAL_OUT ortam
// değişkenleriyle çalıştırılır. Uygulamadaki eşleştirme kodunun AYNISINI
// kullanır; böylece ölçülen doğruluk gerçekten uygulamanın doğruluğudur.
//
// Girdi  (EVAL_CASES): her satırda {"id", "ocr_text", "ocr_barcode"}
// Çıktı  (EVAL_OUT)  : ilk satır {"_meta": {...}}, sonra her vaka için
//                      {"id", "barcode", "candidates": [...], "elapsed_us"}
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_takip/core/models/drug_match.dart';
import 'package:ilac_takip/features/drug_match/drug_matcher.dart';

void main() {
  final casesPath = Platform.environment['EVAL_CASES'];
  final outPath = Platform.environment['EVAL_OUT'];

  test(
    'doğruluk testi tahminleri',
    () async {
      final brands = File('test/fixtures/brand_norms.txt')
          .readAsLinesSync()
          .where((l) => l.isNotEmpty)
          .toList();
      final context = File('test/fixtures/context_tokens.txt')
          .readAsLinesSync()
          .where((l) => l.isNotEmpty);
      final matcher = DrugMatcher([
        for (var i = 0; i < brands.length; i++) (brandNorm: brands[i], drugId: i),
      ], contextTokens: context);

      final out = File(outPath!).openWrite();
      out.writeln(jsonEncode({
        '_meta': {
          'confident_score': DrugMatch.confidentScore,
          'brand_count': matcher.brandCount,
        },
      }));

      for (final line in File(casesPath!).readAsLinesSync()) {
        if (line.trim().isEmpty) continue;
        final c = jsonDecode(line) as Map<String, dynamic>;
        final text = c['ocr_text'] as String? ?? '';
        final given = (c['ocr_barcode'] as String? ?? '').trim();

        final sw = Stopwatch()..start();
        // DrugMatchService.matchDrug ile aynı sıra: önce barkod, sonra metin.
        final barcode = given.isNotEmpty && DrugMatcher.isValidEan13(given)
            ? given
            : DrugMatcher.extractBarcode(text);
        final cands = matcher.matchText(text, limit: 5);
        sw.stop();

        out.writeln(jsonEncode({
          'id': c['id'],
          'barcode': barcode,
          'candidates': [
            for (final k in cands)
              {'brand_norm': k.brandNorm, 'score': k.score, 'matched': k.matchedText},
          ],
          'elapsed_us': sw.elapsedMicroseconds,
        }));
      }
      await out.close();
    },
    skip: (casesPath == null || outPath == null)
        ? 'Sadece tools/eval_accuracy.py ile çalışır'
        : false,
    timeout: Timeout.none,
  );
}
