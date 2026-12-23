import '../../core/models/drug.dart';
import '../../core/models/drug_match.dart';
import '../drug_match/turkish_text.dart';

/// Duyurunun önem derecesi. Arayüz (Hikmet) renk/ikon seçerken kullanabilir.
enum AnnouncementLevel {
  /// Normal bilgi (yeşil/nötr).
  info,

  /// Dikkat: emin olunmayan eşleşme, SKT yaklaşıyor, tarih okunamadı.
  warning,

  /// Tehlike: son kullanma tarihi geçmiş.
  danger,
}

/// Tarama sonucunda hem ekranda gösterilecek hem de sesli okunacak metin.
class ScanAnnouncement {
  const ScanAnnouncement({
    required this.sentences,
    required this.level,
    required this.needsConfirmation,
  });

  /// Sırayla okunacak cümleler (ekranda satır satır da gösterilebilir).
  final List<String> sentences;

  final AnnouncementLevel level;

  /// true ise kullanıcı/aile ilacı onaylamalıdır (emin olunmayan eşleşme).
  final bool needsConfirmation;

  /// TTS'e verilecek tam metin.
  String get text => sentences.join(' ');

  @override
  String toString() => 'ScanAnnouncement($level, onay: $needsConfirmation, "$text")';
}

/// Sesli okunacak Türkçe cümleleri üretir (saf Dart, test edilebilir).
///
/// Bu sınıfta TTS çağrısı yoktur; sadece "ne söyleneceğine" karar verir.
/// Okuma işini `TtsService` yapar.
class SpeechBuilder {
  const SpeechBuilder._();

  // -------------------------------------------------------------------
  // Sabit cümleler
  // -------------------------------------------------------------------

  /// Proje teklif formundaki risk önlemi: uygulama tıbbi tavsiye vermez.
  static const String medicalDisclaimer =
      'Bu uygulama tıbbi tavsiye vermez. '
      'İlaç ve doz için doktorunuza veya eczacınıza danışın.';

  static const String notRecognized =
      'İlaç tanınamadı. Lütfen kutuyu kameraya biraz daha yaklaştırın '
      've tekrar deneyin.';

  static const String expiryUnreadable = 'Son kullanma tarihi okunamadı.';

  /// SKT'ye bu kadar gün kalmışsa "yaklaşıyor" uyarısı verilir.
  static const int expirySoonDays = 30;

  static const List<String> monthNames = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  // -------------------------------------------------------------------
  // Tarama duyurusu
  // -------------------------------------------------------------------

  /// Kamera taramasının sonucunu Türkçe cümlelere çevirir.
  ///
  /// [best]: `matchDrug()` sonucunun ilk elemanı (yoksa null).
  /// [expiry]: Yakup'un OCR'dan çıkardığı son kullanma tarihi (yoksa null).
  ///   Sadece ay/yıl biliniyorsa ayın SON gününü verin.
  /// [ocrText]: Ham OCR metni. Doz, sadece barkodla bulunduysa ya da doz
  ///   rakamı bu metinde geçiyorsa söylenir (yanlış doz söylememek için).
  /// [now]: Testler için; verilmezse şimdiki zaman.
  static ScanAnnouncement scan({
    required DrugMatch? best,
    required DateTime? expiry,
    String ocrText = '',
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final sentences = <String>[];
    var level = AnnouncementLevel.info;
    var needsConfirmation = false;

    // 1) İlaç adı
    if (best == null) {
      sentences.add(notRecognized);
      level = AnnouncementLevel.warning;
    } else {
      final name = spokenDrugName(best.drug,
          includeDose: best.source == MatchSource.barcode ||
              _doseSeenInText(best.drug, ocrText));
      if (best.isConfident) {
        sentences.add('$name.');
      } else {
        sentences.add('Bu ilaç $name olabilir. Lütfen kutuyu kontrol edin.');
        level = AnnouncementLevel.warning;
        needsConfirmation = true;
      }
    }

    // 2) Son kullanma tarihi
    if (expiry == null) {
      if (best != null) {
        sentences.add(expiryUnreadable);
        if (level == AnnouncementLevel.info) level = AnnouncementLevel.warning;
      }
    } else {
      final exp = _dateOnly(expiry);
      final spoken = spokenMonthYear(exp);
      if (today.isAfter(exp)) {
        sentences.add('Dikkat! Bu ilacın son kullanma tarihi geçmiş. '
            'Son kullanma tarihi $spoken. '
            'Bu ilacı kullanmayın, eczacınıza danışın.');
        level = AnnouncementLevel.danger;
      } else if (exp.difference(today).inDays <= expirySoonDays) {
        sentences.add('Dikkat, son kullanma tarihi yaklaşıyor: $spoken.');
        if (level == AnnouncementLevel.info) level = AnnouncementLevel.warning;
      } else {
        sentences.add('Son kullanma tarihi $spoken.');
      }
    }

    return ScanAnnouncement(
      sentences: sentences,
      level: level,
      needsConfirmation: needsConfirmation,
    );
  }

  // -------------------------------------------------------------------
  // Hatırlatma (Hikmet'in bildirimleri için)
  // -------------------------------------------------------------------

  /// İlaç saati geldiğinde okunacak cümle.
  ///
  /// [displayName]: Kullanıcının verdiği özel ad (ilaç kartı) ya da marka.
  static String reminder(String displayName, {DateTime? time}) {
    final who = toSpokenCase(displayName);
    final when = time == null
        ? ''
        : 'Saat ${time.hour.toString().padLeft(2, '0')}.'
            '${time.minute.toString().padLeft(2, '0')}. ';
    return '$when$who ilacınızı alma zamanı geldi. '
        'İlacı aldıktan sonra ekrandaki büyük düğmeye dokunun.';
  }

  // -------------------------------------------------------------------
  // Yardımcılar
  // -------------------------------------------------------------------

  /// "Mart 2028"
  static String spokenMonthYear(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';

  /// İlacın okunacak adı: "Arveles 25 miligram" ya da sadece "Arveles".
  static String spokenDrugName(Drug drug, {bool includeDose = false}) {
    final brand = toSpokenCase(drug.brand);
    if (!includeDose) return brand;
    final dose = spokenDose(drug.name);
    return dose == null ? brand : '$brand $dose';
  }

  static final RegExp _doseRe = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(MCG|MG|ML|G|IU)(?![A-Za-z])',
      caseSensitive: false);

  static const Map<String, String> _unitWords = {
    'mg': 'miligram',
    'mcg': 'mikrogram',
    'ml': 'mililitre',
    'g': 'gram',
    'iu': 'ünite',
  };

  /// Ürün adındaki tek dozu okunur hâle getirir: "25 MG" -> "25 miligram",
  /// "0.75 MG" -> "0,75 miligram".
  ///
  /// Birden fazla doz varsa ("875 MG/125 MG", "10 MG/ML") null döner:
  /// karışık dozu yanlış söylemektense hiç söylememek daha güvenlidir.
  static String? spokenDose(String productName) {
    final matches = _doseRe.allMatches(productName).toList();
    if (matches.length != 1) return null;
    final m = matches.first;
    final after = productName.substring(m.end).trimLeft();
    if (after.startsWith('/') || after.startsWith('+')) return null;
    final number = m.group(1)!.replaceAll('.', ',');
    return '$number ${_unitWords[m.group(2)!.toLowerCase()]}';
  }

  static bool _doseSeenInText(Drug drug, String ocrText) {
    final m = _doseRe.firstMatch(drug.name);
    if (m == null || ocrText.isEmpty) return false;
    final doseNorm = normalize(m.group(1)!); // "12,5" -> "12 5"
    return ' ${normalize(ocrText)} '.contains(' $doseNorm ');
  }

  /// TTS'in harf harf kodlamaması için büyük harfli adı düzeltir:
  /// "ARVELES" -> "Arveles", "DİDERAL" -> "Dideral", "BELOC ZOK" -> "Beloc Zok".
  /// Sesli harf içermeyen kısa kısaltmalar (KKH, XR) büyük kalır;
  /// bunlar zaten harf harf okunmalıdır.
  static String toSpokenCase(String text) {
    return text.split(' ').map((word) {
      return word.split('-').map(_capitalizeTr).join('-');
    }).join(' ');
  }

  static final RegExp _trVowel = RegExp('[aeıioöuüAEIİOÖUÜ]');
  static final RegExp _trSpecific = RegExp('[İŞĞÇÖÜ]');
  static final RegExp _lowerLetter = RegExp('[a-zçğıöşü]');

  /// Telaffuz için büyük harfli kelimeyi küçültür.
  ///
  /// Sorun: TİTCK listesinde yabancı kökenli markalar düz "I" ile yazılır
  /// (ISOPTIN, NEXIUM, CALCIMAX). Türkçe kuralla "I" -> "ı" yaparsak TTS
  /// "Isoptın" diye yanlış okur. Kural:
  /// - Kelimede Türkçe'ye özgü harf (İ Ş Ğ Ç Ö Ü) varsa Türkçe yazılmıştır:
  ///   "I" -> "ı"  (AĞRI -> ağrı, DİDERAL -> dideral)
  /// - Yoksa yabancı ad kabul edilir: "I" -> "i"  (ISOPTIN -> isoptin)
  static String _lowerForSpeech(String w) =>
      _trSpecific.hasMatch(w) ? trLower(w) : w.replaceAll('I', 'i').toLowerCase();

  static String _capitalizeTr(String w) {
    if (w.isEmpty) return w;
    if (_lowerLetter.hasMatch(w)) return w; // zaten karışık yazılmış: "Beloc"
    if (!_trVowel.hasMatch(w)) return w.toUpperCase(); // KKH, XR, D3
    final lower = _lowerForSpeech(w);
    final first = lower[0];
    final upperFirst = switch (first) {
      'i' => 'İ',
      'ı' => 'I',
      _ => first.toUpperCase(),
    };
    return upperFirst + lower.substring(1);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
