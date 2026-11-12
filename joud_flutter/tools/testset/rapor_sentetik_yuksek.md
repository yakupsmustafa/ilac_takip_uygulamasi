# Doğruluk Testi Raporu — Sentetik (300 vaka, gürültü: yuksek)

Tarih: 12.11.2026 20:55  
Vaka sayısı: **300**  
Güven eşiği (DrugMatch.confidentScore): **0.80**

> ⚠️ **SENTETİK VERİ.** Bu sonuçlar TİTCK listesinden üretilmiş yapay kutu metinleriyle ölçülmüştür; gerçek fotoğraf doğruluğu DEĞİLDİR. Eşleştirmeyi geliştirmek ve güven eşiğini ayarlamak için kullanılır.

## İlaç adı

| Ölçüt | Sayı | Oran |
|---|---|---|
| İlk aday doğru | 274 | %91.3 |
| İlk 3 aday içinde | 284 | %94.7 |
| Emin + doğru (doğrudan okunur) | 263 | %87.7 |
| **Emin + YANLIŞ (tehlikeli)** | **9** | **%3.0** |
| Emin değil → kullanıcıya soruldu | 28 | %9.3 |
| ↳ sorulan ama aday doğruydu | 11 | %39.3 |
| Hiç aday yok | 0 | %0.0 |
| Barkodla bulunan | 0 | %0.0 |

## Son kullanma tarihi ve hedef

Bu veri setinde doğru SKT (`true_expiry`) girilmemiş; SKT ve birleşik hedef ölçülemedi.

## Güven eşiği seçimi

Eşik yükseldikçe yanlış ilacı emin şekilde okuma riski azalır ama kullanıcıya daha sık sorulur.

| Eşik | Doğrudan doğru | Doğrudan YANLIŞ | Sorulur |
|---|---|---|---|
| 0.60 | %91.3 | %8.7 | %0.0 |
| 0.65 | %91.3 | %8.3 | %0.3 |
| 0.70 | %91.0 | %6.0 | %3.0 |
| 0.75 | %90.3 | %4.0 | %5.7 |
| 0.80 ← şu an | %87.7 | %3.0 | %9.3 |
| 0.85 | %82.3 | %2.0 | %15.7 |
| 0.90 | %69.0 | %1.0 | %30.0 |
| 0.95 | %58.0 | %1.0 | %41.0 |
| 1.00 | %53.7 | %1.0 | %45.3 |

Süre (eşleştirme, test ortamı): ortalama 121.5 ms, %95'lik 242.0 ms

## Hatalı vakalar (ilk 25 / 26)

| Fotoğraf | Doğru | Tahmin | Puan | Eşleşen metin | Not |
|---|---|---|---|---|---|
| sentetik_0006 | LEFUMIX | TILAC | 0.72 | `tiic` | sentetik gürültü=yuksek |
| sentetik_0022 | PARANOX | SETAMOL | 0.86 | `etamol` | sentetik gürültü=yuksek |
| sentetik_0064 | Dasavec | ETİNİB | 0.83 | `atinib` | sentetik gürültü=yuksek |
| sentetik_0091 | REMEMBA | ONCOPOZİD | 0.62 | `onepezil` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0094 | CEFAKS | SEFOKSIM | 0.89 | `sefuoksim` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0095 | PIROFEN PEDIATRIK | PIROFEN | 1.00 | `pirofen` | sentetik gürültü=yuksek |
| sentetik_0106 | MIKONAFIN | SPOREX | 0.67 | `spre` | sentetik gürültü=yuksek |
| sentetik_0111 | AS-ATOKS | POTEX | 1.00 | `potex` | sentetik gürültü=yuksek |
| sentetik_0120 | MUPIDERM | FARHEM | 0.67 | `farm` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0134 | LUNGES | TILKO | 0.68 | `ilko` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0137 | JULUCA | PAPAVERIN HIDROKLORUR | 0.71 | `rilpiviin hidroklorur` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0146 | BONCURE | B | 0.70 | `b` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0160 | ENIT | ENAPRIL | 0.75 | `ena1aril` | sentetik gürültü=yuksek |
| sentetik_0195 | RAZİNA | SANPA | 0.72 | `5an a` | sentetik gürültü=yuksek |
| sentetik_0202 | ALEMOL | VİVA-C | 0.67 | `ivac` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0205 | DİPON | ASTAT | 0.71 | `asetat` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0215 | KLAX | FELDEN | 0.67 | `nemden` | sentetik gürültü=yuksek |
| sentetik_0219 | PLANOR | LOPID | 0.80 | `lopi` | sentetik gürültü=yuksek |
| sentetik_0236 | TACROTU | ACOMET | 0.67 | `aoet` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0242 | KALSİMAG-D3 | VİTAMAMİN | 0.73 | `vitamih` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0252 | OREOXAL | SEFPODO | 1.00 | `sefpodo` | sentetik gürültü=yuksek |
| sentetik_0255 | ANJIOFLUX | SANTIS | 0.83 | `santic` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0261 | PEDIFEN COLD&FLU | SUPRAFEN | 0.75 | `uprfen` | sentetik gürültü=yuksek marka-kesik |
| sentetik_0283 | REMOXIL | AMOXICIL | 0.89 | `amoxicil1` | sentetik gürültü=yuksek |
| sentetik_0292 | VESISOL | EXEVIS | 0.77 | `exeli5` | sentetik gürültü=yuksek marka-kesik |
