# Hikmet: Yaşlı Uygulaması - Figma Tasarım Sistemi ve İlaç Güvenliği Kılavuzu

Bu belge, **Hikmet: Yaşlı Uygulaması** için ilaç karışıklığını önleme, görme zayıflığına çözüm sunma ve aile takip mekanizmasını destekleyen Figma tasarım standartlarını içerir.

---

## 1. Problem Odaklı Tasarım Bileşenleri (Design Tokens)

| Problem | Figma Çözüm Bileşeni | Görsel Standart |
| :--- | :--- | :--- |
| **Birden Fazla İlacın Karışması** | **Görsel İlaç Etiketi (Visual Pill Tag)** | Kutu rengi (🔴 Kırmızı, 🔵 Mavi, 🟡 Sarı), hap şekli (Tablet, Kapsül, Damla) ve vakit rozeti (Sabah, Öğle, Akşam). |
| **Gözlüğün Yanında Olmaması** | **İlaç Kutusu Büyüteci (Digital Magnifier)** | 2x, 3x ve 4x büyütme alanı, sarı-siyah ters çevrilmiş kontrast filtresi. |
| **Tarihi Geçmiş İlaç Tehlikesi** | **SKT Güvenlik Bariyeri (Expiry Alert)** | Kalın kırmızı çerçeve (#B71C1C), uyarı rozeti ve "İçtim" butonunun kilitlenmesi. |
| **Uzaktaki Ailenin Habersizliği** | **Aileye SMS Bildirimi (Peace-of-Mind Action)** | Tek dokunuşla hazır durum SMS taslağı ("Sabah tansiyon ilacımı aldım"). |

---

## 2. Renk Paleti ve Kontrast Oranları

### A. Standart Yaşlı Modu (Light High-Legibility)
* **Zemin:** `#F8FAFC`
* **Kart Yüzeyleri:** `#FFFFFF`
* **Kenarlık:** `#1E293B` (2.5px - 3.0px)
* **Metin Rengi:** `#0F172A` (15.2:1 Kontrast)
* **Acil & Tarihi Geçmiş İlaç Kırmızısı:** `#B71C1C`
* **İlaç Alındı Onay Yeşili:** `#1B5E20`
* **Büyüteç Vurgu Turuncusu:** `#D97706`

### B. Ultra Yüksek Kontrast Modu (Sarı - Siyah)
* **Zemin:** `#000000` (Saf Siyah)
* **Kart Yüzeyi:** `#121212`
* **Vurgu ve Çerçeveler:** `#FFD600` (Neon Sarı - **19.5:1** kontrast)
* **İkincil İkaz:** `#00E5FF` (Turkuaz)
* **Metin:** Saf Beyaz (#FFFFFF) ve Neon Sarı (#FFD600)

---

## 3. Ekran Hiyerarşisi ve Figma Frame Düzenleri

### 1. Ana Sayfa (Home Frame)
- **Top Bar:** Başlık + [🔊 Sesli Oku] + [🌓 Kontrast Geçişi]
- **Sıradaki İlaç Odak Paneli (Hero Component):**
  - Yeşil kalın çerçeveli büyük kart.
  - Vakit (`SABAH`), Saat (`08:30`), İlaç Adı (`Sabah Tansiyon İlacı`).
  - Görünüm (`🔴 Kırmızı Kutu • Küçük pembe yuvarlak hap`).
  - Tam genişlik buton: `✓ BU İLACI ŞİMDİ İÇTİM`.
- **Hızlı Erişim Kartları:**
  - 🚨 112 Acil Durum & Ailem
  - 💊 İlaçlarım ve Hatırlatıcılar
  - 🔍 İlaç Kutusu Büyüteci & Işık
  - ❤️ Sağlık Takibim (Tansiyon)

### 2. İlaçlarım Ekranı (Medication List Frame)
- **İnternetsiz Bildirim Bilgi Bandı:** "Hatırlatmalar internetsiz olarak cihazınızda çalacaktır."
- **İlaç Kartları:**
  - Kutu Rengi ve Şekli Çipleri
  - Son Kullanma Tarihi Durumu (Geçerli / Süresi Dolmuş)
  - `🔊 Sesli Tarif Dinle` butonu
  - `✓ İlaç Alındı (Aileme SMS Bildir)` butonu

### 3. İlaç Kutusu Büyüteci Ekranı (Magnifier Frame)
- Büyüteç Penceresi (Zoom Preview: 2x, 3x, 4x)
- Sarı-Siyah Yüksek Kontrast Filtresi Butonu
- Kutudaki Son Kullanma Tarihini İnceleme Kılavuzu

---

## 4. Figma Önizleme Dosyası
Tasarımları canlı incelemek için:
👉 [preview/figma_design_preview.html](file:///c:/Users/halan/Desktop/mix\Ders\Projesel\ToplumaHizmet\preview\figma_design_preview.html) dosyasını herhangi bir tarayıcıda açabilirsiniz.
