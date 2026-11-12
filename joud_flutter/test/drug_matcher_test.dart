import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_takip/core/models/drug.dart';
import 'package:ilac_takip/core/models/drug_match.dart';
import 'package:ilac_takip/features/drug_match/drug_match_service.dart';
import 'package:ilac_takip/features/drug_match/drug_matcher.dart';
import 'package:ilac_takip/features/drug_match/ocr_distance.dart';
import 'package:ilac_takip/features/drug_match/turkish_text.dart';

/// Gerçek TİTCK marka listesiyle (test/fixtures/brand_norms.txt,
/// tools/build_drug_db.py üretir) eşleştirme testleri.
void main() {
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

  BrandCandidate? top(String ocr) {
    final r = matcher.matchText(ocr);
    return r.isEmpty ? null : r.first;
  }

  group('ocrDistance', () {
    test('aynı metin = 0', () => expect(ocrDistance('parol', 'parol'), 0));
    test('OCR karışıklığı ucuz (0↔o)',
        () => expect(ocrDistance('par0l', 'parol'), confusableCost));
    test('normal harf hatası = 1', () => expect(ocrDistance('parxl', 'parol'), 1));
    test('erken kesme sonsuz döner',
        () => expect(ocrDistance('abcdefgh', 'zzzzzzzz', maxDist: 2), double.infinity));
  });

  group('Gerçekçi kutu metinleri (hatasız)', () {
    final cases = <String, String>{
      'arveles': 'ARVELES\n25 mg film kaplı tablet\nDeksketoprofen\n'
          '20 film kaplı tablet\nReçete ile satılır.\nMenarini',
      'parol': 'PAROL\n500 mg tablet\nParasetamol\n20 tablet\nAtabay',
      'parol plus': 'PAROL PLUS\n250 mg/150 mg/50 mg\n24 tablet',
      'beloc zok': 'Beloc Zok 100 mg\nKontrollü salımlı film kaplı tablet\n'
          'Metoprolol süksinat\n20 tablet',
      'coraspin': 'CORASPIN 100\nEnterik kaplı tablet\nAsetilsalisilik asit\n30 tablet\nBayer',
      'nexium': 'NEXIUM 40 mg\nEnterik kaplı pellet tablet\nEzomeprazol\n28 tablet',
      'concor': 'Concor 5 mg\n30 lak tablet\nBisoprolol fumarat\nMerck',
    };
    cases.forEach((expected, ocr) {
      test(expected, () {
        final t = top(ocr)!;
        expect(t.brandNorm, expected);
        expect(t.score, greaterThanOrEqualTo(DrugMatch.confidentScore));
      });
    });
  });

  group('OCR hatalı metinler', () {
    final cases = <String, String>{
      'parol': 'PAR0L 500 mg\nTABLET',              // O -> 0
      'nexium': 'NEXlUM 20 mg\nEnterik kapli',        // I -> l
      'coraspin': 'CORASP1N 100\ntablet',            // I -> 1
      'arveles': 'ARVELE5\n25 mg film kapli tablet', // S -> 5
      'beloc zok': 'Bel0c Z0k 50 mg',               // o -> 0 (iki kez)
      'concor': 'CONCR 5 mg\nlak tablet',            // harf eksik
      'glifor': 'GLIF0R 1000 mg\nFilm Tablet',
      'lustral': 'LUSTRAI 50 mg\nfilm kapli tablet', // L -> I
    };
    cases.forEach((expected, ocr) {
      test('$expected  <=  "${ocr.split('\n').first}"', () {
        final r = matcher.matchText(ocr);
        expect(r, isNotEmpty);
        expect(r.first.brandNorm, expected,
            reason: 'Adaylar: ${r.join(', ')}');
      });
    });
  });

  group('Sentetik testte bulunan hatalar (düzeltildi)', () {
    test('etken madde başka bir markanın adı olsa da asıl marka kazanır', () {
      // KALURID kutusunda etken madde "amilorid" yazar; AMILORID diye bir marka da var.
      expect(top('KALURID\n5 mg tablet\namilorid hidroklorür\n20 tablet')!.brandNorm,
          'kalurid');
    });
    test('firma adı marka sanılmaz (SAĞLIK -> SAGLİS değil)', () {
      final r = matcher.matchText('Abdi İbrahim İlaç Sağlık\nReçete ile satılır');
      expect(r.where((c) => c.score >= DrugMatch.confidentScore), isEmpty,
          reason: 'Adaylar: ${r.join(', ')}');
    });
    test('OCR hatalı genel kelime marka sanılmaz (kaplii, recetee)', () {
      final r = matcher.matchText('film kaplii tablet\nRecetee ile satilir');
      expect(r.where((c) => c.score >= DrugMatch.confidentScore), isEmpty,
          reason: 'Adaylar: ${r.join(', ')}');
    });
    test('rakamlı marka: DEVİT-3', () {
      expect(top('DEVİT-3\n50.000 IU oral damla')!.brandNorm, 'devit 3');
    });
    test('4 kelimelik marka: TANTUM VERDE DUO FORTE', () {
      expect(top('TANTUM VERDE DUO FORTE\nsprey')!.brandNorm, 'tantum verde duo forte');
    });
    test('tek harf ile başlayan marka: A-FERIN FORTE', () {
      expect(top('A-FERIN FORTE\nfilm kaplı tablet')!.brandNorm, 'a ferin forte');
    });
    test('gerçek marka bir durak kelimesine benzese de bulunur (KAPRİL)', () {
      expect(top('KAPRİL\n25 mg tablet')!.brandNorm, 'kapril');
    });
  });

  group('Belirsiz / alakasız metinler', () {
    test('sadece uyarı metni: emin sonuç yok', () {
      final r = matcher.matchText(
          'Reçete ile satılır.\nÇocukların göremeyeceği yerlerde saklayınız.\n'
          '25 derecenin altındaki oda sıcaklığında saklayınız.');
      expect(r.where((c) => c.score >= DrugMatch.confidentScore), isEmpty,
          reason: 'Adaylar: ${r.join(', ')}');
    });
    test('boş metin', () => expect(matcher.matchText(''), isEmpty));
    test('kısa marka asla emin sayılmaz', () {
      final r = matcher.matchText('PF dekstroz');
      for (final c in r.where((c) => c.brandNorm.length <= 3)) {
        expect(c.score, lessThan(DrugMatch.confidentScore));
      }
    });
  });

  group('Barkod', () {
    test('EAN-13 doğrulama', () {
      expect(DrugMatcher.isValidEan13('8699508010752'), isTrue);
      expect(DrugMatcher.isValidEan13('8699508010753'), isFalse);
    });
    test('metin içinde düz barkod',
        () => expect(DrugMatcher.extractBarcode('ONADRON\n8699508010752'), '8699508010752'));
    test('boşluklu barkod',
        () => expect(DrugMatcher.extractBarcode('8 699508 010752'), '8699508010752'));
    test('karekod (GS1) metni', () {
      expect(DrugMatcher.extractBarcode('(01)08699508010752(17)280331(10)AB12'),
          '8699508010752');
      expect(DrugMatcher.extractBarcode('010869950801075217280331'), '8699508010752');
    });
    test('hatalı okunmuş barkod reddedilir',
        () => expect(DrugMatcher.extractBarcode('8699508010753'), isNull));
  });

  group('Paket seçimi', () {
    Drug d(int id, String name, {bool suspended = false}) => Drug(
        id: id, barcode: '', name: name, brand: extractBrand(name),
        activeIngredient: '', atcCode: '', company: '', suspended: suspended);

    final packages = [
      d(1, 'ARVELES 12,5 MG FİLM KAPLI TABLET, 20 ADET'),
      d(2, 'ARVELES 25 MG FİLM KAPLI TABLET, 20 ADET'),
      d(3, 'ARVELES 25 MG FİLM KAPLI TABLET, 30 ADET'),
    ];
    Set<String> tokens(String s) => normalize(s).split(' ').toSet();

    test('doz ve adet metne göre seçilir', () {
      expect(DrugMatchService.pickPackage(packages, tokens('ARVELES 25 mg 30 tablet')).id, 3);
      expect(DrugMatchService.pickPackage(packages, tokens('ARVELES 12,5 mg')).id, 1);
    });
    test('askıdaki ürün geri planda', () {
      final p = [d(1, 'X 5 MG TABLET', suspended: true), d(2, 'X 5 MG TABLET')];
      expect(DrugMatchService.pickPackage(p, tokens('X 5 mg')).id, 2);
    });
  });

  test('hız: uzun kutu metni 8.000+ markayla < 500 ms', () {
    const ocr = 'ARVELES\n25 mg film kaplı tablet\nDeksketoprofen trometamol\n'
        '20 film kaplı tablet\nReçete ile satılır.\nKullanmadan önce kullanma '
        'talimatını okuyunuz.\nÇocukların göremeyeceği, erişemeyeceği yerlerde '
        've ambalajında saklayınız.\n25°C altındaki oda sıcaklığında saklayınız.\n'
        'Menarini Sağlık ve İlaç San. Tic. A.Ş. İstanbul\nSKT: 03/2028  Seri: AB1234';
    final sw = Stopwatch()..start();
    final r = matcher.matchText(ocr);
    sw.stop();
    // ignore: avoid_print
    print('Süre: ${sw.elapsedMilliseconds} ms, sonuç: ${r.first}');
    expect(r.first.brandNorm, 'arveles');
    expect(sw.elapsedMilliseconds, lessThan(500));
  });
}
