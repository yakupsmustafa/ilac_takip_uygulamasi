import 'package:flutter_test/flutter_test.dart';
import 'package:ilac_takip/core/models/drug.dart';
import 'package:ilac_takip/core/models/drug_match.dart';
import 'package:ilac_takip/features/drug_match/turkish_text.dart';
import 'package:ilac_takip/features/speech/speech_builder.dart';

void main() {
  Drug drug(String name) => Drug(
      id: 1, barcode: '8699508010752', name: name, brand: extractBrand(name),
      activeIngredient: '', atcCode: '', company: '', suspended: false);

  DrugMatch match(String name,
          {double score = 0.95, MatchSource source = MatchSource.text}) =>
      DrugMatch(drug: drug(name), score: score, source: source, matchedText: '');

  final today = DateTime(2026, 11, 12);
  const arveles = 'ARVELES 25 MG FİLM KAPLI TABLET, 20 ADET';

  group('toSpokenCase (TTS harf harf okumasın)', () {
    test('ARVELES', () => expect(SpeechBuilder.toSpokenCase('ARVELES'), 'Arveles'));
    test('DİDERAL', () => expect(SpeechBuilder.toSpokenCase('DİDERAL'), 'Dideral'));
    test('yabancı ad: NEXIUM (I -> i)',
        () => expect(SpeechBuilder.toSpokenCase('NEXIUM'), 'Nexium'));
    test('Türkçe yazılmış: AĞRI (I -> ı)',
        () => expect(SpeechBuilder.toSpokenCase('AĞRI KESİCİ'), 'Ağrı Kesici'));
    test('İZMİR', () => expect(SpeechBuilder.toSpokenCase('İZMİR'), 'İzmir'));
    test('BELOC ZOK', () => expect(SpeechBuilder.toSpokenCase('BELOC ZOK'), 'Beloc Zok'));
    test('karışık yazılmış ad olduğu gibi kalır',
        () => expect(SpeechBuilder.toSpokenCase('Beloc Zok'), 'Beloc Zok'));
    test('ISOPTIN KKH (yabancı ad, kısaltma büyük kalır)',
        () => expect(SpeechBuilder.toSpokenCase('ISOPTIN KKH'), 'İsoptin KKH'));
    test('CALCIMAX-D3',
        () => expect(SpeechBuilder.toSpokenCase('CALCIMAX-D3'), 'Calcimax-D3'));
  });

  group('spokenDose', () {
    test('tek doz', () => expect(SpeechBuilder.spokenDose(arveles), '25 miligram'));
    test('ondalık nokta -> virgül',
        () => expect(SpeechBuilder.spokenDose('ONADRON 0.75 MG TABLET'), '0,75 miligram'));
    test('mcg', () => expect(SpeechBuilder.spokenDose('X 100 MCG TABLET'), '100 mikrogram'));
    test('karışık doz söylenmez',
        () => expect(SpeechBuilder.spokenDose('AUGMENTIN 875 MG/125 MG TABLET'), isNull));
    test('mg/ml söylenmez',
        () => expect(SpeechBuilder.spokenDose('PAROL 10 MG/ML INFUZYON'), isNull));
    test('doz yok', () => expect(SpeechBuilder.spokenDose('MAJEZIK % 0.25 GARGARA'), isNull));
  });

  test('spokenMonthYear',
      () => expect(SpeechBuilder.spokenMonthYear(DateTime(2028, 3, 31)), 'Mart 2028'));

  group('scan duyurusu', () {
    test('emin + SKT ileride + doz OCR metninde var', () {
      final a = SpeechBuilder.scan(
          best: match(arveles), expiry: DateTime(2028, 3, 31),
          ocrText: 'ARVELES 25 mg', now: today);
      expect(a.text, 'Arveles 25 miligram. Son kullanma tarihi Mart 2028.');
      expect(a.level, AnnouncementLevel.info);
      expect(a.needsConfirmation, isFalse);
    });

    test('doz OCR metninde yoksa söylenmez (yanlış doz riski)', () {
      final a = SpeechBuilder.scan(
          best: match(arveles), expiry: DateTime(2028, 3, 31),
          ocrText: 'ARVELES', now: today);
      expect(a.sentences.first, 'Arveles.');
    });

    test('barkodla bulunduysa doz söylenir', () {
      final a = SpeechBuilder.scan(
          best: match(arveles, score: 1, source: MatchSource.barcode),
          expiry: DateTime(2028, 3, 31), now: today);
      expect(a.sentences.first, 'Arveles 25 miligram.');
    });

    test('emin değil -> onay istenir', () {
      final a = SpeechBuilder.scan(
          best: match(arveles, score: 0.70), expiry: DateTime(2028, 3, 31),
          ocrText: 'ARVELE5', now: today);
      expect(a.sentences.first, 'Bu ilaç Arveles olabilir. Lütfen kutuyu kontrol edin.');
      expect(a.needsConfirmation, isTrue);
      expect(a.level, AnnouncementLevel.warning);
    });

    test('SKT geçmiş -> tehlike', () {
      final a = SpeechBuilder.scan(
          best: match(arveles), expiry: DateTime(2026, 10, 31), now: today);
      expect(a.level, AnnouncementLevel.danger);
      expect(a.text, contains('son kullanma tarihi geçmiş'));
      expect(a.text, contains('Ekim 2026'));
      expect(a.text, contains('kullanmayın'));
    });

    test('SKT bugün -> henüz geçmemiş ama yaklaşıyor', () {
      final a = SpeechBuilder.scan(best: match(arveles), expiry: today, now: today);
      expect(a.level, AnnouncementLevel.warning);
      expect(a.text, contains('yaklaşıyor'));
    });

    test('SKT 30 gün içinde -> uyarı', () {
      final a = SpeechBuilder.scan(
          best: match(arveles), expiry: DateTime(2026, 11, 30), now: today);
      expect(a.text, contains('yaklaşıyor: Kasım 2026'));
      expect(a.level, AnnouncementLevel.warning);
    });

    test('SKT okunamadı', () {
      final a = SpeechBuilder.scan(best: match(arveles), expiry: null, now: today);
      expect(a.sentences.last, SpeechBuilder.expiryUnreadable);
      expect(a.level, AnnouncementLevel.warning);
    });

    test('ilaç bulunamadı ama SKT okundu', () {
      final a = SpeechBuilder.scan(best: null, expiry: DateTime(2020, 1, 31), now: today);
      expect(a.sentences.first, SpeechBuilder.notRecognized);
      expect(a.level, AnnouncementLevel.danger); // SKT geçmiş uyarısı yine de verilir
    });

    test('hiçbir şey okunamadı', () {
      final a = SpeechBuilder.scan(best: null, expiry: null, now: today);
      expect(a.sentences, [SpeechBuilder.notRecognized]);
    });
  });

  test('hatırlatma cümlesi', () {
    expect(SpeechBuilder.reminder('TANSİYON İLACI', time: DateTime(2026, 1, 1, 9, 5)),
        'Saat 09.05. Tansiyon İlacı ilacınızı alma zamanı geldi. '
        'İlacı aldıktan sonra ekrandaki büyük düğmeye dokunun.');
  });
}
