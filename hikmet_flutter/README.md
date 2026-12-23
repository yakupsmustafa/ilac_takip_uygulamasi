# Hikmet: Yaşlı Uygulaması (İlaç Güvenliği ve Asistanı)

> **Topluma Hizmet Uygulamaları Projesi**  
> Flutter, Riverpod, Çevrimdışı Yerel Bildirimler (`flutter_local_notifications`), WCAG AAA Yüksek Kontrast ve TalkBack Erişilebilirliği ile geliştirilmiştir.

---

## 🎯 Projenin Temel Problemi ve Yaşlı Kısmının Çözümü

### Yaşanan Sorunlar (Problem Tanımı):
1. **Birden Fazla İlaç ve Karışıklık:** Yaşlı bireyler günde 4-5 farklı ilaç kullanmakta; isimlerini, dozlarını ve sabah/öğle/akşam vakitlerini karıştırabilmektedir.
2. **Görme Zayıflığı & Gözlüğün Yanında Olmaması:** İlaç kutularındaki minik yazılar ve son kullanma tarihleri gözlüksüz asla okunamamaktadır.
3. **Tarihi Geçmiş veya Yanlış İlaç Kullanımı:** Son kullanma tarihi (SKT / EXP) geçmiş ilaçlar fark edilmeden içilmekte ve zehirlenme riski doğurmaktadır.
4. **Uzaktaki Aile Bireylerinin Takipsizliği:** Aile bireyleri yaşlıyla aynı evde yaşamadığı için ilaçların alınıp alınmadığını teyit edememektedir.

---

## 💡 "Hikmet" Yaşlı Kısmının Getirdiği 4 Temel Çözüm

### 1. 💊 Görsel ve Sesli İlaç Kimliği (Karışıklığa Son)
- **Kutu Rengi ve Şekil:** Sadece karmaşık kimyasal ilaç adı yazılmaz; *"Kırmızı kutudaki küçük pembe yuvarlak hap"*, *"Sarı kutudaki mor kapsül"* şeklinde yaşlının kolayca tanıyacağı görsel etiketler sunulur.
- **Vakit Gruplaması:** 🌅 Sabah, ☀️ Öğle, 🌆 Akşam ve 🌙 Gece olarak gruplanır.
- **Sıradaki İlaç Odak Paneli:** Ana sayfada o anda içilmesi gereken ilaç devasa bir odak kartı olarak yer alır.
- **Sesli İlaç Tarifi (TTS):** Gözlüğü yanında olmayan yaşlı için ilacın adını, dozunu ve ne için olduğunu tek tuşla yüksek sesle Türkçe seslendirir.

### 2. 🔍 İlaç Kutusu Büyüteci ve Işık Modu
- Gözlüğü yanında olmayan yaşlı bireylerin kutu üzerindeki küçük prospektüs ve son kullanma tarihi yazılarını **2x, 3x ve 4x (Devasa)** oranında büyüterek incelemesini sağlar.
- Sarı-Siyah yüksek kontrast filtresi ile silik kutu yazılarını netleştirir.

### 3. ⛔ Son Kullanma Tarihi (SKT) Güvenlik Uyarısı
- Her ilacın son kullanma tarihi sistemde tutulur.
- Eğer ilacın süresi geçmişse kart **KIRMIZI ÇERÇEVEYE** alınır ve üzerine devasa:  
  `⚠️ DİKKAT: Bu ilacın son kullanma tarihi GEÇMİŞTİR! Asla içmeyiniz!` uyarısı basılır. TalkBack bunu öncelikli anons eder.
- Süresi dolan ilacın "İçtim" butonu kilitlenir.

### 4. 📲 Aile Bireylerine Uzaktan Takip & SMS Bilgilendirmesi
- Yaşlı ilacını alıp "İlacı İçtim" butonuna bastığında, tek dokunuşla çocuğuna/yakınına:  
  *"Merhaba Ahmet, sabah tansiyon ilacımı (1 tablet) saat 08:35 itibarıyla aldım. Bilgine."*  
  içerikli hazır SMS taslağı sunulur. Uzaktaki aile bireyinin içi rahat eder.

---

## 📴 İnternetsiz Bildirim (`flutter_local_notifications`)
- Yaşlıların telefonlarında Wi-Fi veya mobil veri kapalı olsa dahi alarmlar telefonun yerel `AlarmManager` servisiyle tam vaktinde çalar.
- Sunucu bağımlılığı yoktur, veri gizliliği tamdır.

---

## 👁️ Erişilebilirlik (Büyük Yazı, Yüksek Kontrast, TalkBack)
- **Yazı Büyüklüğü:** 18sp - 34sp taban boyutu (1.15x, 1.35x ve 1.60x büyütme).
- **Yüksek Kontrast Modu:** Saf Siyah zemin üzerine Neon Sarı (`#FFD600`) ile **19.5:1** kontrast oranı.
- **TalkBack:** Tüm bileşenlerde Türkçe `Semantics` açıklamaları ve dokunma için `HapticFeedback` titreşimleri.

---

## 📁 Proje Klasör Yapısı

```
ToplumaHizmet/
├── lib/
│   ├── main.dart                          # Servisler ve başlatma
│   ├── app.dart                           # Tema ve dinamik font ölçekleyici
│   ├── core/
│   │   ├── constants/ (app_colors, app_strings)
│   │   ├── services/ (notification_service, storage_service, tts_service)
│   │   └── theme/ (app_theme - Açık & Sarı-Siyah tema)
│   ├── models/
│   │   ├── medication_reminder.dart       # Görsel tarif, SKT ve aile SMS modeli
│   │   ├── emergency_contact.dart         # 112 ve takipçi aile bireyleri
│   │   ├── health_record.dart             # Tansiyon, nabız ve şeker
│   │   └── app_settings.dart              # Font ölçeği ve kontrast ayarları
│   ├── screens/
│   │   ├── home/home_screen.dart          # Sıradaki ilaç odak paneli & ana menü
│   │   ├── medications/                   # İlaç planı, SKT uyarıları ve ekleme
│   │   ├── magnifier/magnifier_screen.dart# İlaç kutusu büyüteci & okuma kılavuzu
│   │   ├── emergency/emergency_screen.dart# 112 ambulans & aileye acil SMS
│   │   ├── health/health_screen.dart      # Büyük tansiyon stepper'ları
│   │   ├── wisdom/wisdom_screen.dart      # Sesli sağlık tavsiyeleri
│   │   └── settings/settings_screen.dart  # Yazı boyutu & TalkBack rehberi
│   └── widgets/ (accessible_button, accessible_card, semantic_header)
├── preview/
│   └── figma_design_preview.html          # Tarayıcıda çalışan canlı Figma prototipi
├── FIGMA_DESIGN_SYSTEM.md                 # Figma arayüz ve bileşen spesifikasyonu
├── TALKBACK_TEST_GUIDE.md                 # TalkBack adım adım test yönergesi
└── pubspec.yaml                           # Paket bağımlılıkları
```

---

## 🚀 Çalıştırma

```bash
cd ToplumaHizmet
flutter pub get
flutter run
```
*Tasarımı ve çalışan ekranları Flutter kurmadan hemen görmek için `preview/figma_design_preview.html` dosyasını tarayıcınızda açabilirsiniz.*
