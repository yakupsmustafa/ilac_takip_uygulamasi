# Ekran Bağlantı Planı

Bu plan, Yaman, Hikmet ve Joud'un ekranlarının ve Yakup'un OCR modülünün Firebase veri katmanına (`lib/data`) nasıl bağlanacağını anlatır. Bağlantıya PR #4 (`tuana-backend` → `main`) birleştirildikten ve güvenlik kuralları yayınlandıktan sonra başlanır.

**Kurallar:**

- Her bağlantı güncel `main`'den açılan yeni bir branch'te ve ayrı bir PR ile yapılır.
- Ekranlar Firestore'a doğrudan yazmaz; `lib/data` altındaki hazır sınıfları kullanır. Alan adları ve yetkiler `DATA_MODEL.md` dosyasında, kullanım örnekleri README'nin "Firebase ve backend" bölümünde.
- Kimse başkasının dosyasını haber vermeden değiştirmez. Veri katmanında eksik bir fonksiyon çıkarsa Tuana ekler.

## Genel sıra

1. PR #4 birleştirilir, Tuana güvenlik kurallarını Firebase'e yayınlar.
2. **1. hafta, Yaman:** Ana uygulamada Firebase açılır; giriş ekranı, aile paneli ve ilaç ekleme veri katmanına bağlanır. Diğer bağlantılar bunun üzerine kurulduğu için ilk sırada.
3. **2. hafta, Hikmet ve Joud (paralel):** Hikmet yaşlı ekranlarını, Joud ilaç listesini (arama) ve sesli okumayı ana uygulamaya taşır. Farklı klasörlerde çalıştıkları için birbirlerini beklemezler.
4. **2.–3. hafta, Yakup:** OCR telefonda ML Kit ile ayrı bir özellik olarak hazırlanır, sonra ilaç ekleme formuna bağlanır.
5. **3. hafta sonu, hep birlikte:** Gerçek telefonda uçtan uca deneme: aile hesabı → yaşlıyı kodla bağlama → ilaç ekleme → "aldım" → aile panelinde görme. Sunumdan önce hata düzeltmeye zaman kalır.

Haftalar dersin teslim tarihine göre kaydırılabilir.

## Ortak kararlar

- **Tek uygulama, iki rol:** Uygulama `lib/screens/auth/auth_gate.dart` ile açılır. Aile üyesi giriş yapınca aile paneline, yaşlının telefonu kodla bağlanınca yaşlı ana ekranına gider.
- **Tek sesli okuma servisi:** Joud'un `TtsService` sınıfı kullanılır; Hikmet'in ayrı `TtsService` sınıfı kaldırılır. İki servis aynı anda konuşursa sesler karışır.
- **Durum yönetimi:** Tek bir yönteme zorlanmaz. Ortak nokta `lib/data` altındaki sınıflardır. Yaman ve Joud `StreamBuilder` kullanır; Hikmet Riverpod ile devam eder ve provider'ları bu sınıfları sarar. İkisi aynı uygulamada sorunsuz çalışır.
- **Paketler:** Ana `pubspec.yaml`'a eklenecekler: `flutter_riverpod`, `flutter_local_notifications`, `timezone`, `shared_preferences`, `url_launcher`, `flutter_tts`, `intl`, `sqflite`, `path`.
- **Web:** `sqflite` web'de çalışmaz. İlaç arama yalnızca Android'de olur; web'de bu alan gizlenir.
- **Ekranda Türkçe, veritabanında kod:** Renk, şekil, aç/tok ve vakit veritabanına kod olarak yazılır (ör. `kirmizi`). Ekranda gösterilecek Türkçe ad her seçeneğin `label` alanındadır (ör. `ColorTag.kirmizi.label` → "Kırmızı").
- **Seçenek listeleri değişmez:** Yaşlı kullanıcı için seçenek az tutulur; listede olmayan bir şekil `diger` olarak seçilir ve ayrıntısı görünüm tarifine, zamanlama ayrıntısı nota yazılır.

## Yaman: aile paneli ve ilaç ekleme

**Şu an:** `lib/medication_model.dart` bir ilacın her şeyini tek belgede tutuyor (saatler listesi, base64 fotoğraf, "bugün alındı mı", geçmiş) ve en üstteki `medications` koleksiyonuna yazıyor. Bu koleksiyon yeni veri modelinde yok ve kurallar izin vermiyor; bu yüzden ana uygulama şimdilik yerel modda çalışıyor.

| Şu anki kod | Yeni karşılığı |
| --- | --- |
| `MedicationRepository.getMedicationsStream()` | `MedicationsRepository().watchMedications(familyId)` |
| `addOrUpdateMedication(...)` | `saveWithTimes(familyId, ilac, saatler, uid: uid)` (ilaç ve saatler tek seferde) |
| `times` listesi | Her saat ayrı `schedules` belgesi (`saveWithTimes` halleder) |
| `imageBase64` | `MedicationPhotoRepository().savePhoto(...)` ve `getPhotoBytes(...)` → `Image.memory` |
| `isTakenToday`, `toggleMedicationTaken` | `IntakeRepository().watchDosesForDay(...)`, `markTaken(...)`, `undo(...)` |
| `history` (`UsageLog`) | `IntakeRepository().watchHistory(familyId)` |
| `deleteMedication` | Aile üyesi: `deleteMedication` (kalıcı) veya `deactivateMedication` (pasif) |
| `usageNote` ("Tok Karnına") | `mealRelation` (`ac` / `tok` / `farketmez`) + `note` |
| `expiryDate` ("MM/YYYY") | `expiryMonth` ("YYYY-MM"); çeviri için `Formats.expiryFromDisplay` ve `Formats.expiryToDisplay` |

**Yapılacaklar:**

1. `lib/main.dart`: Firebase'i başlat, açılış ekranını `AuthGate` yap.
2. Aile paneli: takip edilen aileleri `FamilyService().watchFamiliesOfMember(uid)` ile göster; seçili ailenin ilaçlarını ve bugünün dozlarını listele.
3. İlaç ekleme formu: yeni `Medication` modelini doldur, `saveWithTimes` ile kaydet; fotoğrafı ilaç kaydedildikten sonra `savePhoto` ile ekle.
4. Eski `lib/medication_model.dart` kaldırılır.
5. Joud'un modülü gelince resmî ad alanına ilaç arama (otomatik tamamlama) eklenir.

## Hikmet: yaşlı ekranları

**Şu an:** `hikmet_flutter/` ayrı bir proje; veriyi telefonda (`shared_preferences`) tutuyor, Riverpod kullanıyor. Alanları yeni modelle büyük ölçüde aynı, çünkü veri modeli bu alanlara göre yazıldı.

| Şu anki kod | Yeni karşılığı |
| --- | --- |
| `MedicationReminder` (bir hatırlatma = bir saat) | `Medication` (ilaç kartı) + `MedicationSchedule` (her saat ayrı) |
| `hour`, `minute` | `time` ("08:30"); `timeSlot` saatten otomatik bulunur |
| `isTaken`, `toggleTaken`, `resetDailyTaken` | `IntakeRepository`: `markTaken`, `markSkipped`, `undo`. Kayıtlar güne göre tutulduğu için günlük sıfırlama gerekmez. |
| `EmergencyContact` | `EmergencyContactsRepository` (alanlar aynı; tek öncelikli kişi) |
| `HealthRecord.timestamp` | `measuredAt`; tansiyon, nabız ve şeker artık isteğe bağlı → `HealthRecordsRepository` |
| `AppSettings` | Değişmez, telefonda kalır |
| Bildirimler | `schedules` belgelerinden kurulur; bildirim kimliği = saat belgesinin kimliği |

**Değer eşleştirme** (ekrandaki Türkçe değer → veritabanı kodu):

| Hikmet'teki değer | Kod |
| --- | --- |
| Kırmızı, Mavi, Sarı, Yeşil, Beyaz, Mor | `kirmizi`, `mavi`, `sari`, `yesil`, `beyaz`, `mor` |
| Yuvarlak Tablet, Kapsül, Şurup, Damla | `yuvarlak`, `kapsul`, `surup`, `damla` |
| Oval Tablet | `diger`; şekil ayrıntısı görünüm tarifine yazılır (ör. "Sarı kutudaki beyaz oval hap") |
| Aç karnına, Tok karnına | `ac`, `tok` |
| Yemekten 30 dk önce | `ac`; "Yemekten 30 dk önce" bilgisi `note` alanına yazılır |
| Sabah, Öğle, Akşam, Gece | `sabah`, `ogle`, `aksam`, `gece` |

**Yapılacaklar:**

1. Ekranlar ana uygulamaya taşınır (öneri: `lib/screens/elder/`).
2. Ana ekran: `watchDosesForDay` ile bugünün dozları; "Aldım" düğmesi `markTaken(..., source: IntakeSource.elder)`.
3. Yaşlı ilacı silemez, yalnızca pasifleştirebilir: "sil" düğmesi `deactivateMedication` çağırır.
4. Acil kişiler ve sağlık ölçümleri ilgili repository'lere bağlanır; 112 araması ve SMS olduğu gibi kalır.
5. Bildirimler `watchSchedules` değiştikçe yeniden kurulur.
6. `shared_preferences` yalnızca ayarlar için kalır.

## Joud: ilaç listesi ve sesli okuma

**Şu an:** `joud_flutter/` ayrı bir proje. TİTCK listesi telefonda SQLite veritabanında (`assets/db/drugs.db`, yaklaşık 6 MB). Eşleştirme servisi ve sesli okuma hazır ve testleri var.

| Joud'un `Drug` alanı | Yeni `Medication` alanı |
| --- | --- |
| `brand` ("ARVELES") | `customName` için öneri (kullanıcı değiştirebilir) |
| `name` (tam ürün adı) | `officialName` |
| `activeIngredient` | `activeIngredient` |
| `barcode` | `barcode` |

**Yapılacaklar:**

1. `lib/core/models/drug*.dart`, `lib/features/drug_match/` ve `lib/features/speech/` ana uygulamaya taşınır; veritabanı `assets/db/` altına konur.
2. Yaman'ın formunda `DrugMatchService.searchDrugs` ile otomatik tamamlama.
3. `TtsService` uygulamanın tek sesli okuma servisi olur; hatırlatma cümleleri için `SpeechBuilder.reminder` kullanılır.
4. Testleri ana projede çalışır hâle getirilir.

## Yakup: OCR ve son kullanma tarihi

**Şu an:** `ocr_python/` bilgisayarda çalışan bir Python modülü (EasyOCR). Çıktısındaki `son_kullanma_tarihi` ("YYYY-MM") yeni modeldeki `expiryMonth` alanıyla birebir aynı biçimde.

Python kodu telefonda çalışmaz. İki yol var:

- **Telefonda ML Kit (öneri):** Flutter'da `google_mlkit_text_recognition` ile metin okunur; `tarih_ayristir.py` kuralları Dart'a çevrilir. Ücretsiz, internetsiz çalışır. Okunan metin doğrudan Joud'un `matchDrug(rawText)` fonksiyonuna verilir.
- **Sunucu:** Python kodu bir sunucuda çalışır. Firebase Cloud Functions kartlı Blaze planı gerektirdiği için önerilmez.

**Karar:** Telefonda ML Kit kullanılır (Yakup'un onayıyla, çünkü modül onun). Python'daki tarih kuralları Dart'a çevrilerek telefonda kullanılır.

## Tuana'nın desteği

- PR #4 birleşince güvenlik kurallarını yayınlamak.
- Her bağlantı PR'ını veri tarafından incelemek.
- Veri katmanında eksik çıkan fonksiyonları eklemek.
- Emülatör ve örnek veri konusunda yardım etmek.

## Alınan kararlar

- **Yeni seçenek kodu eklenmez.** "Oval Tablet" → `diger` + görünüm tarifi; "Yemekten 30 dk önce" → `ac` + not. Backend'de değişiklik gerekmez.
- **Durum yönetimi serbest.** Yaman ve Joud `StreamBuilder`, Hikmet Riverpod kullanır; hepsi aynı `lib/data` sınıflarını kullanır.
- **OCR telefonda ML Kit ile yapılır** (Yakup'un onayıyla). Ücretsiz ve internetsiz çalışır; sunucu ya da kartlı plan gerekmez.
- **Sıra:** 1. hafta Yaman, 2. hafta Hikmet ve Joud paralel, 2.–3. hafta Yakup, 3. hafta sonu hep birlikte uçtan uca deneme. Tarihler dersin teslim tarihine göre netleşecek.
