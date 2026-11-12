# 💊 İlaç Takip

Yaşlı bireylerin ilaçlarını ve günlük kullanım durumlarını aile üyelerinin kolayca takip edebilmesi için hazırlanmış Flutter arayüzü.

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-cross--platform-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white" alt="Dart 3.14+">
  <img src="https://img.shields.io/badge/Durum-Arayüz%20geliştirme-2C5E58" alt="Arayüz geliştirme aşamasında">
</p>

## ✨ Uygulamada neler var?

| Alan | Yapılabilenler |
|---|---|
| **Aile paneli** | İlaç kartlarını, toplam ilaç sayısını ve alınan/bekleyen durumlarını görüntüleme |
| **İlaç listesi** | Tüm ilaçları, bekleyenleri veya alınanları filtreleme |
| **İlaç kartı oluşturma** | Kamera veya galeriden kutu fotoğrafı ekleme; özel ad, kutudaki resmi ad, kullanım notu ve son kullanma tarihi girme |
| **Saat planı** | Bir veya daha fazla kullanım saati seçme ve ilaç kartında görüntüleme |
| **Günlük takip** | İlacı “Alındı” olarak işaretleme veya yeniden bekliyor durumuna alma |
| **Kullanım geçmişi** | Geçmiş kayıtlarını ve planlanan saatleri inceleme |
| **Kart yönetimi** | İlaç bilgilerini düzenleme, detaylarını görme ve kartı silme |

## 🧭 Ekran akışı

```mermaid
flowchart LR
    A[👨‍👩‍👧 Aile paneli] --> B[💊 İlaç kartları]
    A --> C[📋 Kullanım geçmişi]
    B --> D[➕ Yeni ilaç]
    D --> E[📷 Fotoğraf]
    E --> F[📝 İlaç bilgileri]
    F --> G[🕒 Kullanım saatleri]
    G --> H[✅ İlaç kartı]
    H --> I[📖 Detay ve geçmiş]
```

## 🛠️ Teknolojiler

- **Flutter** ve **Dart** ile çok platformlu arayüz
- **Material 3** bileşenleri ve koyu yeşil renk teması
- **image_picker** ile kamera/galeri erişimi
- Firebase etkinleştirildiğinde **Cloud Firestore** üzerinden ilaç verisi akışı

## 🚀 Çalıştırma

Gereksinimler: Flutter SDK ve Dart SDK (`pubspec.yaml` içindeki SDK aralığıyla uyumlu).

```bash
git clone https://github.com/yakupsmustafa/ilac_takip_uygulamasi.git
cd ilac_takip_uygulamasi
git switch hikmet-arayuz
flutter pub get
flutter run
```

## 💾 Veri saklama durumu

Firebase başlatılmadığında uygulama ilaçları çalışma belleğinde tutar; uygulama kapatıldığında bu yerel veriler kalıcı olmaz. Firestore desteği model ve repository katmanında bulunur, ancak `Firebase.initializeApp()` çağrısı şu an kapalıdır. Kalıcı ortak kullanım için Firebase projesi, platform yapılandırma dosyaları ve uygulama başlangıç ayarı eklenmelidir.

Kullanım saatleri arayüzde plan olarak saklanır. Mevcut bağımlılıklarda işletim sistemi bildirimi veya arka planda alarm kuran bir paket bulunmadığından, bu sürüm cihaz bildirimi göndermez.

## 🗂️ Önemli dosyalar

```text
lib/
├── main.dart                   # Uygulama başlangıcı ve tema
├── family_panel_screen.dart    # Aile paneli, ilaç kartları ve geçmiş
├── add_medication_screen.dart  # İlaç ekleme/düzenleme adımları
└── medication_model.dart       # İlaç, kullanım kaydı ve veri repository'si
```

## 🧪 Geliştirme

Kod analizi için:

```bash
flutter analyze
```

Bu proje ilaç kullanımını hatırlatmayı ve takibi kolaylaştırmayı amaçlayan bir arayüz çalışmasıdır; profesyonel sağlık tavsiyesinin veya doğrulanmış bir ilaç hatırlatma sisteminin yerine geçmez.
