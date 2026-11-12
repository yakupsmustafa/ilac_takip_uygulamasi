import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_takip/features/drug_match/turkish_text.dart';

/// Python ile ortak test vakaları: tools/normalize_cases.json
/// Bu testler geçiyorsa Dart ve Python normalleştirmesi aynı sonucu veriyor.
void main() {
  final cases = jsonDecode(
    File('tools/normalize_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  group('normalize (Python ile ortak vakalar)', () {
    for (final c in cases['normalize'] as List) {
      final given = c[0] as String;
      final expected = c[1] as String;
      test('"$given"', () => expect(normalize(given), expected));
    }
  });

  group('extractBrand (Python ile ortak vakalar)', () {
    for (final c in cases['extract_brand'] as List) {
      final given = c[0] as String;
      final expected = c[1] as String;
      test('"$given"', () => expect(extractBrand(given), expected));
    }
  });

  test('trLower Türkçe I/İ kuralı', () {
    expect(trLower('IĞDIR'), 'ığdır');
    expect(trLower('İZMİR'), 'izmir');
  });
}
