# tools/ — İlaç veritabanı ve doğruluk betikleri (Joud)

## Kurulum (bir kez)
```bash
python -m venv .venv
.venv\Scripts\python -m pip install pandas openpyxl
```

## İlaç listesini güncelleme (ayda bir)
1. Güncel Excel'i indirin: https://www.titck.gov.tr/dinamikmodul/85
   ("Ruhsatlı Beşeri Tıbbi Ürünler Listesi") → `data/raw/` klasörüne koyun.
2. Dönüştürün:
   ```bash
   .venv\Scripts\python tools/build_drug_db.py data/raw/<dosya>.xlsx
   ```
3. `assets/db/drugs.db` ve `assets/db/drugs_version.txt` güncellenir.
   Uygulama yeni sürümü ilk açılışta otomatik olarak cihaza kopyalar.

## Testler
```bash
.venv\Scripts\python tools/test_turkish_text.py   # Python normalleştirme
flutter test test/turkish_text_test.dart          # Dart normalleştirme (aynı vakalar)
```
`normalize_cases.json` iki tarafın ortak test vakalarıdır. `turkish_text.py`
veya `turkish_text.dart` değişirse ikisini birlikte güncelleyin.

## Doğruluk testi (hedef: isim + SKT ≥ %90)
```bash
# Gerçek test seti
.venv\Scripts\python tools/eval_accuracy.py tools/testset/labels.csv

# Sentetik (gerçek fotoğraflar hazır olana kadar)
.venv\Scripts\python tools/eval_accuracy.py --sentetik 300 --gurultu orta
.venv\Scripts\python tools/eval_accuracy.py --sentetik 300 --gurultu orta --tek-satir
```
Eşleştirme, uygulamadaki Dart kodunun aynısıyla yapılır
(`test/eval/predict_test.dart`). Rapor `tools/testset/rapor_*.md`,
hatalı vakalar `tools/testset/hatalar_*.csv` olarak yazılır.

### `tools/testset/labels.csv` sütunları
| Sütun | Açıklama | Örnek |
|---|---|---|
| `photo` | Fotoğraf dosya adı (`tools/testset/photos/` içinde) | `kutu_001.jpg` |
| `true_barcode` | Kutudaki barkod (en güvenilir doğru cevap) | `8699508010752` |
| `true_name` | Barkod yoksa ilacın adı | `Arveles 25 mg` |
| `true_expiry` | Kutudaki gerçek SKT | `03/2028` |
| `ocr_text` | OCR'ın okuduğu ham metin (Yakup) | çok satırlı olabilir |
| `ocr_barcode` | OCR/karekod okuyucunun bulduğu barkod (varsa) | |
| `ocr_expiry` | OCR'ın bulduğu SKT (Yakup: `YYYY-MM`) | `2028-03` |
| `note` | Serbest not (ışık, açı...) | `loş ışık` |

Fotoğraflarda kişisel bilgi (eczane etiketi, hasta adı) görünmemelidir.

## Dosyalar
| Dosya | Görev |
|---|---|
| `build_drug_db.py` | TİTCK Excel → SQLite (`assets/db/drugs.db`) |
| `turkish_text.py` | Türkçe normalleştirme + marka adı çıkarma |
| `normalize_cases.json` | Python/Dart ortak test vakaları |
| `test_turkish_text.py` | Python testleri |
| `eval_accuracy.py` | Doğruluk testi + Türkçe rapor |
| `synthetic_ocr.py` | Sentetik OCR verisi (gürültülü kutu metinleri) |
