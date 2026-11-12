# Doğruluk Testi Raporu — Sentetik (300 vaka, gürültü: orta, tek satır)

Tarih: 12.11.2026 20:54  
Vaka sayısı: **300**  
Güven eşiği (DrugMatch.confidentScore): **0.80**

> ⚠️ **SENTETİK VERİ.** Bu sonuçlar TİTCK listesinden üretilmiş yapay kutu metinleriyle ölçülmüştür; gerçek fotoğraf doğruluğu DEĞİLDİR. Eşleştirmeyi geliştirmek ve güven eşiğini ayarlamak için kullanılır.

## İlaç adı

| Ölçüt | Sayı | Oran |
|---|---|---|
| İlk aday doğru | 285 | %95.0 |
| İlk 3 aday içinde | 286 | %95.3 |
| Emin + doğru (doğrudan okunur) | 282 | %94.0 |
| **Emin + YANLIŞ (tehlikeli)** | **2** | **%0.7** |
| Emin değil → kullanıcıya soruldu | 16 | %5.3 |
| ↳ sorulan ama aday doğruydu | 3 | %18.8 |
| Hiç aday yok | 0 | %0.0 |
| Barkodla bulunan | 0 | %0.0 |

## Son kullanma tarihi ve hedef

Bu veri setinde doğru SKT (`true_expiry`) girilmemiş; SKT ve birleşik hedef ölçülemedi.

## Güven eşiği seçimi

Eşik yükseldikçe yanlış ilacı emin şekilde okuma riski azalır ama kullanıcıya daha sık sorulur.

| Eşik | Doğrudan doğru | Doğrudan YANLIŞ | Sorulur |
|---|---|---|---|
| 0.60 | %95.0 | %4.3 | %0.7 |
| 0.65 | %95.0 | %3.0 | %2.0 |
| 0.70 | %94.7 | %1.7 | %3.7 |
| 0.75 | %94.0 | %1.0 | %5.0 |
| 0.80 ← şu an | %94.0 | %0.7 | %5.3 |
| 0.85 | %92.7 | %0.3 | %7.0 |
| 0.90 | %82.7 | %0.3 | %17.0 |
| 0.95 | %76.3 | %0.3 | %23.3 |
| 1.00 | %74.0 | %0.3 | %25.7 |

Süre (eşleştirme, test ortamı): ortalama 141.8 ms, %95'lik 265.3 ms

## Hatalı vakalar (ilk 25 / 15)

| Fotoğraf | Doğru | Tahmin | Puan | Eşleşen metin | Not |
|---|---|---|---|---|---|
| sentetik_0041 | METAZON | FELDEN | 0.67 | `nemden` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0063 | JADİROX | TIODERMA | 0.53 | `biofarma` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0070 | AZRO | FELDEN | 0.67 | `nemden` | sentetik gürültü=orta tek-satır |
| sentetik_0111 | AS-ATOKS | POTEX | 0.71 | `apotex` | sentetik gürültü=orta tek-satır |
| sentetik_0133 | MAJEZIK DUO | FLUIBRON | 0.64 | `flurbiproen` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0142 | CODACTIV M | CUTMIRAT | 0.66 | `butamirat` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0178 | DEFEKS | METORFAN | 1.00 | `metorfan` | sentetik gürültü=orta tek-satır |
| sentetik_0204 | IKOREL | Foradil | 0.60 | `hikorandil` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0219 | PLANOR | FITO | 0.75 | `fitm` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0222 | ALFAMET | LEVOPRONT FORT | 0.64 | `levorotaory` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0223 | TETRADOX | DOLOCAINE | 0.51 | `doxycycline` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0229 | SEPARMOL-K | FOSFAT-EX | 0.70 | `fo sfat 25` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0237 | GERAL | ALMİBA | 0.67 | `amba` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0260 | Azedok Plus | KLORA | 0.83 | `kloral` | sentetik gürültü=orta tek-satır marka-kesik |
| sentetik_0287 | NADACNE | RINOGEST | 0.62 | `inogens` | sentetik gürültü=orta tek-satır marka-kesik |
