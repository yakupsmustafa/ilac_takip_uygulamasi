# Joud — Sesli okuma, ilaç veri listesi ve eşleştirme

Ekip projesindeki görevim: kamera/OCR'ın okuduğu metinden **ilacı TİTCK listesiyle
bulmak** ve ilaç adı + son kullanma tarihini **Türkçe sesli okumak**.

> Bu klasör, ekip README'sindeki kurala göre şimdilik **ayrı bir Flutter projesi**
> olarak duruyor (paket adı `ilac_takip`). Ana uygulamaya (`its`) entegrasyon
> aşağıdaki "Entegrasyon rehberi"ne göre yapılabilir.

## ⚠️ Birleştirecek kişi için önemli not: gerçek doğruluk henüz ölçülmedi

Teklif formundaki hedef: **"İlaç adı ve SKT'nin doğru sesli okunma oranı ≥ %90"**
(farklı ilaç kutularından oluşan test seti).

- Eşleştirme şu ana kadar **sadece sentetik veriyle** ölçüldü (TİTCK listesinden
  üretilmiş, OCR hatası eklenmiş 300 yapay kutu metni):
  orta gürültüde ilk aday doğru **%95**, "emin + yanlış" **%0,7**
  (ayrıntı: `tools/testset/rapor_sentetik_*.md`). **Bu gerçek doğruluk değildir.**
- Elimizde Türk ilaç kutusu fotoğrafları + OCR çıktısı olmadığı için **gerçek
  doğruluk ve SKT doğruluğu ölçülmedi.**
- **Lütfen birleştirmeden önce/sonra doğrulayın:** Türk ilaç kutusu fotoğraflarında
  OCR'ı çalıştırıp `tools/testset/labels.csv` dosyasını doldurun ve
  `python tools/eval_accuracy.py tools/testset/labels.csv` çalıştırın
  (sütunlar `tools/README.md` içinde). İtalyan veri setindeki ilaçlar TİTCK
  listesinde olmadığı için ilaç adı testi için uygun değildir.

## Neler hazır

| Parça | Dosya | Durum |
|---|---|---|
| TİTCK ilaç listesi → SQLite (23.137 ürün, 8.358 marka) | `tools/build_drug_db.py` → `assets/db/drugs.db` | ✅ |
| OCR hatalarına dayanıklı eşleştirme (PAR0L → PAROL), barkod/karekod | `lib/features/drug_match/` | ✅ |
| Türkçe sesli okuma (flutter_tts), SKT uyarıları | `lib/features/speech/` | ✅ telefonda denendi |
| Doğruluk testi betiği (uygulamanın Dart koduyla) | `tools/eval_accuracy.py` | ✅ (gerçek veri bekliyor) |
| Kullanıcı denemesi anketi (Google Forms) + analiz | `tools/survey/` | ✅ (henüz uygulanmadı) |
| Test sayfası (elle OCR metni girip dinleme) | `lib/features/drug_match/debug/scan_test_page.dart` | geçici |

Testler: `flutter test` → 89 test geçiyor. Python: `python tools/test_turkish_text.py`.

## Ekip için API

```dart
import 'package:ilac_takip/features/drug_match/drug_match_service.dart';
import 'package:ilac_takip/features/speech/speech_builder.dart';
import 'package:ilac_takip/features/speech/tts_service.dart';

final service = await DrugMatchService.create();

// 1) Kamera/OCR (Yakup): ham metni ver — satırları "\n" ile ayırmak daha iyi sonuç verir
final matches = await service.matchDrug(ocrRawText, barcode: karekodBarkodu);

// 2) Ne söyleneceğine karar ver (SKT sadece ay/yıl biliniyorsa ayın SON günü)
final duyuru = SpeechBuilder.scan(
  best: matches.isEmpty ? null : matches.first,
  expiry: skt,            // DateTime? — "2028-03" ise DateTime(2028, 4, 0)
  ocrText: ocrRawText,
);

// 3) Oku ve ekranda göster
await TtsService.instance.speakAll(duyuru.sentences);
// duyuru.level: info / warning / danger  (renk için)
// duyuru.needsConfirmation == true ise kullanıcıdan ONAY alın

// Hatırlatma (Hikmet):
await TtsService.instance.speak(SpeechBuilder.reminder('Tansiyon ilacı', time: saat));

// İlaç ekleme formu otomatik tamamlama (Yaman):
final oneriler = await service.searchDrugs('arve');
```

- `DrugMatch.isConfident` (puan ≥ 0,80) **false** ise "Bu ilaç X olabilir, kontrol edin"
  denir ve onay istenir (teklif formundaki risk önlemi).
- Doz sadece barkodla bulunduysa ya da doz rakamı OCR metninde geçiyorsa söylenir.
- **Uygulamada tek bir `TtsService` olmalı** (iki TTS aynı anda konuşmasın).

## Entegrasyon rehberi (ana uygulama `its` için)

1. **Kopyalanacaklar:** `lib/core/models/` (drug.dart, drug_match.dart),
   `lib/features/drug_match/`, `lib/features/speech/`, `assets/db/`
   (drugs.db, drugs_version.txt). İstenirse `tools/` ve `test/`.
2. **Import'lar:** `package:ilac_takip/...` → `package:its/...`
3. **pubspec.yaml:**
   ```yaml
   dependencies:
     sqflite: ^2.4.6
     path: ^1.9.1
     flutter_tts: ^4.2.5
   flutter:
     assets:
       - assets/db/drugs.db
       - assets/db/drugs_version.txt
   ```
4. **android/app/src/main/AndroidManifest.xml** → `<queries>` içine (Android 11+ TTS için):
   ```xml
   <intent>
       <action android:name="android.intent.action.TTS_SERVICE"/>
   </intent>
   ```
5. Bu projedeki `lib/main.dart` ve test sayfası **geçicidir**, ana uygulamaya
   kopyalanması gerekmez.
6. `test/fixtures/` dosyaları `tools/build_drug_db.py` tarafından üretilir.

## Açık konular (ekip kararı gerekiyor)
- OCR telefonda nasıl çalışacak (ML Kit mi, sunucu mu)? Eşleştirme ikisinde de çalışır.
- SKT biçimi tek olmalı (OCR: `2028-03`, ilaç kartı modeli: `03/2028`).
- Karekod (DataMatrix) okunursa barkod ve SKT `(17)` alanından %100 doğru gelir.

## Kurulum
```bash
flutter pub get
flutter test
flutter run
```
İlaç listesini güncellemek (ayda bir): bkz. `tools/README.md`.

> Uygulama tıbbi tavsiye vermez. OCR ve eşleştirme sonuçları hatalı olabilir;
> ilaç adı, doz ve SKT kutu üzerinden doğrulanmalıdır.
