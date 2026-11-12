# Doğruluk Testi Raporu — Sentetik (300 vaka, gürültü: az)

Tarih: 12.11.2026 20:56  
Vaka sayısı: **300**  
Güven eşiği (DrugMatch.confidentScore): **0.80**

> ⚠️ **SENTETİK VERİ.** Bu sonuçlar TİTCK listesinden üretilmiş yapay kutu metinleriyle ölçülmüştür; gerçek fotoğraf doğruluğu DEĞİLDİR. Eşleştirmeyi geliştirmek ve güven eşiğini ayarlamak için kullanılır.

## İlaç adı

| Ölçüt | Sayı | Oran |
|---|---|---|
| İlk aday doğru | 282 | %94.0 |
| İlk 3 aday içinde | 283 | %94.3 |
| Emin + doğru (doğrudan okunur) | 282 | %94.0 |
| **Emin + YANLIŞ (tehlikeli)** | **0** | **%0.0** |
| Emin değil → kullanıcıya soruldu | 17 | %5.7 |
| ↳ sorulan ama aday doğruydu | 0 | %0.0 |
| Hiç aday yok | 1 | %0.3 |
| Barkodla bulunan | 0 | %0.0 |

## Son kullanma tarihi ve hedef

Bu veri setinde doğru SKT (`true_expiry`) girilmemiş; SKT ve birleşik hedef ölçülemedi.

## Güven eşiği seçimi

Eşik yükseldikçe yanlış ilacı emin şekilde okuma riski azalır ama kullanıcıya daha sık sorulur.

| Eşik | Doğrudan doğru | Doğrudan YANLIŞ | Sorulur |
|---|---|---|---|
| 0.60 | %94.0 | %5.3 | %0.3 |
| 0.65 | %94.0 | %4.3 | %1.3 |
| 0.70 | %94.0 | %0.3 | %5.3 |
| 0.75 | %94.0 | %0.0 | %5.7 |
| 0.80 ← şu an | %94.0 | %0.0 | %5.7 |
| 0.85 | %92.7 | %0.0 | %7.0 |
| 0.90 | %90.7 | %0.0 | %9.0 |
| 0.95 | %86.7 | %0.0 | %13.0 |
| 1.00 | %86.0 | %0.0 | %13.7 |

Süre (eşleştirme, test ortamı): ortalama 88.4 ms, %95'lik 180.2 ms

## Hatalı vakalar (ilk 25 / 18)

| Fotoğraf | Doğru | Tahmin | Puan | Eşleşen metin | Not |
|---|---|---|---|---|---|
| sentetik_0004 | ALBİTROL | MONIDAZOL | 0.66 | `ornidazol` | sentetik gürültü=az marka-kesik |
| sentetik_0015 | PHARMASPIRIN | ASIST | 0.68 | `asit` | sentetik gürültü=az marka-kesik |
| sentetik_0024 | RATEBİR | ASTAT | 0.62 | `a setat` | sentetik gürültü=az marka-kesik |
| sentetik_0076 | EPIXX | — | 0.00 | `` | sentetik gürültü=az marka-kesik |
| sentetik_0094 | CEFAKS | ORAKSETIL | 0.67 | `aksetie` | sentetik gürültü=az marka-kesik |
| sentetik_0111 | AS-ATOKS | POTEX | 0.71 | `apotex` | sentetik gürültü=az |
| sentetik_0112 | PROGESTAN | OSIBAN | 0.67 | `isikan` | sentetik gürültü=az marka-kesik |
| sentetik_0117 | LEVOXIMED | FELDEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0119 | OPAGIS | LANSOPROL | 0.70 | `lansoprazol` | sentetik gürültü=az marka-kesik |
| sentetik_0123 | BRİMODER | TARTADA | 0.64 | `tartarat` | sentetik gürültü=az marka-kesik |
| sentetik_0163 | FENOSTER-COMBİ | FUARTE | 0.64 | `fumarate` | sentetik gürültü=az marka-kesik |
| sentetik_0180 | Solurex | NETFEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0186 | CLİNDATRE | FELDEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0211 | TANTUM VERDE DUO FORTE | FELDEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0236 | TACROTU | PANOLIMUS | 0.67 | `tcrolimus` | sentetik gürültü=az marka-kesik |
| sentetik_0248 | SPYLACTON | FELDEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0250 | LETROKS | FELDEN | 0.67 | `nemden` | sentetik gürültü=az marka-kesik |
| sentetik_0256 | İTOVEBİ | NOACNE | 0.51 | `roche` | sentetik gürültü=az marka-kesik |
