# İlk geliştirme rehberi ve Git iş akışı

> **Arşiv.** Bu belge ilk planı ve ekip içi çalışma yöntemini korur. Güncel özellikler, emülatör proje kimliği ve kurulum için [README](README.md) dosyasını kullanın. Buradaki eski örnek veri komutu yerel veriyi temizleyebilir.

> Yaşlı bireylerin ilaçlarını daha kolay, güvenli ve düzenli takip edebilmesi; aile üyelerinin de ilaç kullanım durumunu izleyebilmesi için geliştirilen mobil uygulama projesi.

## 📌 Proje hakkında

İlaç Takip Sistemi, özellikle yaşlı kullanıcıların ilaç isimlerini ve son kullanma tarihlerini görüntüden okuyabilmesini, ilaç saatlerini takip edebilmesini ve ilaç bilgilerine erişebilmesini hedefler. Aile üyeleri de kendilerine ait panel üzerinden ilaç planını ve kullanım kayıtlarını takip edebilecektir.

Proje geliştirme aşamasındadır. Aşağıdaki özelliklerin bazıları prototip olarak hazırlanmış, bazıları ise entegrasyon veya test aşamasındadır. Bu README, tamamlanmamış özellikleri çalışıyor gibi göstermemek için hedeflenen özellikleri ve mevcut ilerlemeyi ayrı tutar.

### 🎯 Hedeflenen özellikler

- **Kamera ve OCR:** İlaç kutusu fotoğrafından ilaç adı ve son kullanma tarihinin okunması.
- **İlaç adı eşleştirme:** OCR sonucunun ilaç listesiyle karşılaştırılması.
- **Sesli okuma:** İlaç bilgilerinin Türkçe seslendirilmesi.
- **Yaşlı kullanıcı ekranı:** Büyük, anlaşılır arayüz ve ilaç hatırlatmaları.
- **Aile paneli:** İlaç kartları, ilaç ekleme ve kullanım geçmişinin takibi.
- **Veri yönetimi:** Firebase üzerinde kullanıcı, ilaç ve takip bilgilerinin yönetilmesi.

> ⚠️ **Sağlık uyarısı:** OCR ve ilaç eşleştirme sonuçları hatalı olabilir. Kullanıcı, ilaç adını, dozunu ve son kullanma tarihini kutu/etiket üzerinden doğrulamalıdır. Uygulama tıbbi tavsiye yerine geçmez.

## 🛠️ Teknolojiler

| Alan | Teknoloji |
| --- | --- |
| Mobil uygulama | Flutter / Dart |
| Backend ve veri | Firebase (Authentication, Firestore; geliştirme aşamasında) |
| OCR prototipi | Python, EasyOCR, OpenCV |
| Metin işleme ve eşleştirme | Regex, RapidFuzz |
| Kaynak kod yönetimi | Git ve GitHub |
| Görev takibi | GitHub Issues ve Projects |

Python OCR modülünün Flutter ile bağlantısı henüz entegrasyon aşamasındadır. Python betiklerinin mobil uygulamada doğrudan çalıştığı varsayılmamalıdır.

## 👥 Ekip ve görev dağılımı

| Kişi | Sorumluluk | Başlangıç branch'i |
| --- | --- | --- |
| Yakup | Kamera, OCR, son kullanma tarihi tespiti, koordinasyon | `yakup-ocr` |
| Hikmet | Yaşlı kullanıcı ekranları, erişilebilirlik, hatırlatma işlevleri | `hikmet-arayuz` |
| Yaman | Aile paneli, ilaç kartları, ilaç ekleme | `aile-paneli` |
| Joud | Sesli okuma, ilaç veri listesi ve eşleştirme | `joud-ses` |
| Tuana | Firebase, veri tabanı, güvenlik kuralları ve backend | `tuana-backend` |

Bu branch'ler ilk çalışmalar için oluşturulmuştur. **Yeni özelliklerde güncel `main` üzerinden yeni branch açılır.**

## 📁 Proje yapısı

Repository zaman içinde değişecektir. Şu anki çalışmalardan bilinen ana parçalar:

```text
ilac_takip_uygulamasi/
├── lib/                  # Mevcut Flutter uygulamasının Dart kodları
├── android/              # Flutter Android yapılandırması
├── ios/                  # Flutter iOS yapılandırması (varsa)
├── lib/data/             # Firebase veri katmanı: modeller, servisler, repository'ler
├── firebase_tests/       # Güvenlik kuralı testleri ve emülatör örnek verisi (Node.js)
├── firestore.rules       # Firestore güvenlik kuralları
├── DATA_MODEL.md         # Veri modeli: koleksiyonlar, alanlar, yetkiler
├── ENTEGRASYON_PLANI.md  # Ekranların veri katmanına bağlanma planı
├── ocr_python/           # Python OCR ve tarih tespit betikleri
├── pubspec.yaml          # Flutter bağımlılıkları
└── README.md             # Bu rehber
```

Hikmet'in ayrı Flutter projesi ilk aşamada `hikmet_flutter/` gibi ayrı bir klasörde korunabilir. Bu geçici yapı, tek uygulama hâline entegrasyonun tamamlandığı anlamına gelmez. Klasörler için son karar, ilgili Pull Request incelemesinde verilir.

---

# 🔥 Firebase ve backend

Bu bölüm Firebase kurulumunu, veri katmanının ekranlardan nasıl kullanılacağını ve testlerin nasıl çalıştırılacağını anlatır. Veri modelinin ayrıntıları (koleksiyonlar, alanlar, kim neyi yapabilir) [DATA_MODEL.md](DATA_MODEL.md) dosyasındadır. Ekranların bu veri katmanına nasıl bağlanacağı (kişi başı plan ve alınan kararlar) [ENTEGRASYON_PLANI.md](ENTEGRASYON_PLANI.md) dosyasındadır. Sorular için: Tuana.

## Firebase projesi

| | |
| --- | --- |
| Proje | `ilac-takip-46e1d` (ücretsiz Spark planı, kart gerekmez) |
| Giriş | Authentication: e-posta/şifre (aile üyeleri) ve anonim (yaşlının telefonu, davet koduyla) |
| Veri tabanı | Cloud Firestore, `eur3` (Avrupa), production modu + `firestore.rules` |
| Fotoğraflar | Firestore'da küçültülmüş olarak (Firebase Storage kullanılmaz) |
| Uygulamalar | Android ve Web |

Firebase konsoluna erişmek isteyen ekip üyeleri Tuana'dan davet ister.

**Gizli bilgiler:** `lib/firebase_options.dart` ve `android/app/google-services.json` gizli değildir; herkesin aynı projeye bağlanabilmesi için repoda tutulur. Servis hesabı JSON dosyaları, özel anahtarlar, `.env` dosyaları ve şifreler **asla** GitHub'a yüklenmez (`.gitignore` bunları engeller).

## Kurulum (bir kez)

1. Flutter bağımlılıkları:

   ```bash
   flutter pub get
   ```

2. Emülatör ve testler için [Node.js](https://nodejs.org) (LTS) ve **Java 21** (Firebase Emulator Java ister) kurulu olmalıdır. Sonra Firebase CLI ve test paketleri:

   ```bash
   npm install -g firebase-tools
   ```

   ```bash
   npm --prefix firebase_tests install
   ```

3. Gerçek Firebase projesinde işlem yapacaksanız (yalnızca kuralları yayınlarken gerekir): `firebase login`

## Emülatörle çalıştırma (önerilen)

Geliştirme sırasında gerçek veri tabanı yerine bilgisayardaki **Firebase Emulator** kullanılır; böylece gerçek veriler bozulmaz.

1. Bir terminalde emülatörleri başlatın (açık kalsın):

   ```bash
   firebase emulators:start
   ```

2. İkinci bir terminalde örnek veriyi yükleyin. Bu komut bir aile üyesi hesabı, "Ayşe Teyze" ailesi, 3 ilaç, son 7 günün kayıtları, acil kişiler, ölçümler ve bir yaşlı davet kodu oluşturur; giriş bilgilerini ekrana yazar:

   ```bash
   npm --prefix firebase_tests run seed
   ```

3. Uygulamayı emülatöre bağlı çalıştırın:

   ```bash
   flutter run -d chrome -t lib/main_auth_demo.dart --dart-define=USE_EMULATOR=true
   ```

- `lib/main_auth_demo.dart`, giriş ve aile ekranlarını denemek için ayrı bir giriş noktasıdır; `lib/main.dart` değişmedi.
- Ana uygulama (`lib/main.dart`, aile paneli) şimdilik Firebase'i başlatmaz ve yerel modda çalışır. Ekranlar bu veri katmanına bağlandığında Firebase orada da açılacak.
- Android emülatöründe bilgisayara `10.0.2.2` adresiyle ulaşılır: `--dart-define=EMULATOR_HOST=10.0.2.2` ekleyin.
- Emülatördeki veriler http://localhost:4000 adresinde görülebilir. Emülatör kapanınca veriler silinir; örnek veri komutu tekrar çalıştırılabilir.
- `USE_EMULATOR` verilmezse uygulama gerçek Firebase projesine bağlanır.

## Veri katmanını ekranlardan kullanma

Ekranlar Firestore'a doğrudan yazmaz; `lib/data` altındaki hazır sınıfları kullanır. Bu sınıflar alan adlarını, güvenlik kurallarına uygun yazmayı ve Türkçe hata mesajlarını kendisi halleder.

```dart
import 'package:its/data/models/models.dart';
import 'package:its/data/repositories/repositories.dart';
import 'package:its/data/services/auth_service.dart';
import 'package:its/data/services/family_service.dart';

final meds = MedicationsRepository();
final intake = IntakeRepository();

// İlaç ve saatlerini tek seferde kaydet
final id = await meds.saveWithTimes(familyId, medication, ['08:00', '20:00'], uid: uid);

// Bugünün dozları (canlı): her biri ilaç + saat + durum (alındı / atlandı / bekliyor / alınmadı)
intake.watchDosesForDay(familyId, DateTime.now()).listen((doses) { /* ... */ });

// "Aldım" — aynı doza iki kez basılsa da tek kayıt olur
await intake.markTaken(familyId,
    medication: dose.medication, schedule: dose.schedule, day: DateTime.now(),
    uid: uid, source: IntakeSource.elder);
```

| Sınıf | Ne yapar | Kullanacak ekranlar |
| --- | --- | --- |
| `AuthService` | Aile üyesi kaydı/girişi, yaşlının kodla girişi, çıkış | Giriş ekranları |
| `FamilyService` | Aile oluşturma, davet kodu, katılma, aileden ayrılma | Aile paneli |
| `MedicationsRepository` | İlaç ve saat ekleme, düzenleme, pasifleştirme, silme | İlaç ekleme, ilaç kartları (Yaman) |
| `IntakeRepository` | Bugünün dozları, "aldım" / "atladım" / geri al, geçmiş | Yaşlı ana ekranı (Hikmet), aile paneli (Yaman) |
| `MedicationPhotoRepository` | Kutu fotoğrafını küçültüp kaydetme, okuma, silme | İlaç ekleme (Yaman) |
| `EmergencyContactsRepository` | Acil kişiler, öncelikli kişi | Acil durum ekranı (Hikmet) |
| `HealthRecordsRepository` | Tansiyon, nabız, şeker ölçümleri | Sağlık takibi (Hikmet) |

Hatalar `ServiceException` olarak gelir; `e.message` doğrudan ekranda gösterilebilir.

## Testler

```bash
flutter test test/data
```

Güvenlik kuralı testleri emülatörü kendisi açıp kapatır (`demo-` ile başlayan proje kimliği yalnızca emülatörde çalışır):

```bash
firebase emulators:exec --only firestore --project demo-ilac-takip "npm --prefix firebase_tests test"
```

## Güvenlik kurallarını yayınlama

`firestore.rules` değişikliği Pull Request ile `main`'e alındıktan sonra Tuana yayınlar:

```bash
firebase deploy --only firestore:rules
```

---

# 🚀 Git ve GitHub kullanım rehberi

## 1. Temel kavramlar

| Kavram | Anlamı |
| --- | --- |
| **Repository (repo)** | Projenin Git ile takip edilen dosyalarının ve geçmişinin bulunduğu alan. |
| **Clone** | GitHub'daki repository'nin bilgisayara ilk kez indirilmesi. |
| **Branch** | Ana kodu bozmadan ayrı bir geliştirme hattı. |
| **main** | İncelenmiş ve ortak kullanıma alınmış kodların bulunduğu ana branch. |
| **Pull** | Uzak repository'deki yeni commit'leri bilgisayara alma ve mevcut branch'e uygulama. |
| **Add / Stage** | Commit'e girecek değişiklikleri seçme. |
| **Commit** | Seçilen değişikliklerin yerel Git geçmişine kaydı. |
| **Push** | Yerel commit'leri GitHub'a gönderme. |
| **Pull Request (PR)** | Bir branch'teki değişikliklerin `main` ile birleştirilmesi için inceleme isteği. |
| **Merge** | Onaylanan değişiklikleri hedef branch ile birleştirme. |
| **Issue** | Yapılacak işin, hatanın veya geliştirmenin takip kaydı. |

**Kısa fark:** `clone` ilk indirmedir; `pull` mevcut yerel projeyi günceller; `push` yerel commit'leri GitHub'a gönderir. GitHub'a kod göndermek, otomatik olarak `main` branch'ine birleştirmek değildir.

## 2. İlk kurulum: Clone

Bilgisayarınızda Git kurulu olmalıdır. Terminal (PowerShell veya VS Code Terminal) açın ve projeyi saklamak istediğiniz klasöre geçin.

```powershell
git --version
git clone https://github.com/yakupsmustafa/ilac_takip_uygulamasi.git
cd ilac_takip_uygulamasi
```

Repository **private** olduğundan GitHub hesabınızın erişim yetkisi ve uygun kimlik doğrulaması gerekir. `git clone` işlemi normalde yalnızca **bir kez** yapılır; her değişiklikte yeniden klonlamayın.

İlk defa Git kullanıyorsanız kendi bilgilerinizle yapılandırın:

```powershell
git config --global user.name "Ad Soyad"
git config --global user.email "github-icin-kullandiginiz-eposta"
```

## 3. İlk kod yüklemesi: Önceden oluşturulmuş branch

İlk çalışmaları için ekip branch'leri önceden açılmıştır. Klonlama sonrasında kendi branch'inize geçin:

```powershell
git switch hikmet-arayuz
# Joud:  git switch joud-ses
# Tuana: git switch tuana-backend
```

Mevcut çalışmanızı önce yedekleyin. Kodları ortak repository içine yerleştirirken başka ekip üyelerinin dosyalarını silmeyin veya üzerine yazmayın. Özellikle ayrı Flutter projelerinde `lib/main.dart`, `pubspec.yaml` ve platform dosyaları çakışabilir. Önce uygun ayrı klasörde koruyun, entegrasyonu ayrıca planlayın.

```powershell
git status
git add <ilgili-klasor-veya-dosya>
git diff --cached --stat
git commit -m "Ilk modul eklendi"
git push -u origin <kendi-branch-adiniz>
```

`<...>` bölümleri örnek yer tutucudur; kendi gerçek klasör veya branch adınızı yazın. `git add .` kullanılabilir ancak önce `git status`, sonra `git diff --cached` ile hangi dosyaların eklendiğini kontrol edin.

GitHub'da **Compare & pull request** seçin; **base: `main`**, **compare: kendi branch'iniz** olacak. PR açın ve inceleme bekleyin. Doğrudan merge yapmayın.

## 4. Her yeni özellik veya hata düzeltmesi

Örnek: Hikmet yeni bir ilaç hatırlatma ekranı ekleyecek.

**A. Önce mevcut çalışmalarınızın kaydedilmiş olduğundan emin olun:**

```powershell
git status
```

Kaydedilmemiş değişiklikler varsa bunları önce commit edin veya güvenli şekilde saklayın. **`git reset --hard` kullanarak değişiklikleri silmeyin.**

**B. Güncel `main` üzerinden yeni branch oluşturun:**

```powershell
git switch main
git pull --ff-only origin main
git switch -c feature/hikmet-hatirlatma-ekrani
```

**C. Kodunuzu değiştirin ve test edin.**

**D. Değişiklikleri inceleyip commit oluşturun:**

```powershell
git status
git add lib/
git diff --cached
git commit -m "Hatirlatma ekrani gelistirildi"
```

`git add lib/` sadece örnektir; gerçekten değiştirdiğiniz dosyaları seçin. Silinen dosyaların da commit'e girebileceğini unutmayın.

**E. Yeni branch'i GitHub'a gönderin:**

```powershell
git push -u origin feature/hikmet-hatirlatma-ekrani
```

**F. PR açın:** `feature/hikmet-hatirlatma-ekrani` → `main`. Açıklamada neler değiştiğini, nasıl test edildiğini ve ilgili Issue numarasını yazın.

**G. PR üzerinde düzeltme istenirse:** Aynı branch üzerinde değiştirip tekrar `git add`, `git commit`, `git push` yapın. Açık PR otomatik güncellenir; yeni PR açmanız gerekmez.

**H. PR merge edildikten sonra:**

```powershell
git switch main
git pull --ff-only origin main
```

Sonraki işe bu güncel `main` üzerinden yeni branch açarak başlayın.

## 5. Günlük kullanılan Git komutları

| Komut | İşlevi |
| --- | --- |
| `git status` | Değişen, yeni ve silinen dosyaları gösterir. |
| `git branch` | Yerel branch'leri listeler. |
| `git branch -a` | Yerel ve uzak branch'leri listeler. |
| `git branch --show-current` | Aktif branch'i gösterir. |
| `git switch main` | `main` branch'ine geçer. |
| `git switch -c feature/isim` | Yeni branch oluşturup ona geçer. |
| `git fetch origin` | Uzak değişiklikleri indirir; çalışma dosyalarına uygulamaz. |
| `git pull --ff-only origin main` | Güncel `main` değişikliklerini, mümkünse hızlı ileri sararak alır. |
| `git add dosya.py` | Belirli bir dosyayı commit için hazırlar. |
| `git add -A` | Tüm ekleme, düzenleme ve silmeleri hazırlar; dikkatli kullanın. |
| `git diff` | Henüz stage edilmemiş değişiklikleri gösterir. |
| `git diff --cached` | Commit'e girecek değişiklikleri gösterir. |
| `git restore --staged dosya.py` | Dosyayı commit hazırlığından çıkarır; çalışma dosyasını silmez. |
| `git commit -m "Aciklama"` | Yerel değişiklik kaydı oluşturur. |
| `git push -u origin branch-adi` | Branch'i GitHub'a gönderir ve takip bağlantısı kurar. |
| `git log --oneline -5` | Son 5 commit'i gösterir. |

### Dosya ekleme, değiştirme ve silme

- **Ekleme:** Dosyayı uygun klasöre oluşturun, `git add dosya` ile hazırlayın.
- **Değiştirme:** Dosyayı düzenleyin, test edin, `git diff` ile kontrol edin, commit edin.
- **Silme:** Silmenin doğru olduğundan emin olun; `git rm dosya` ile silme işlemini stage edin. Başka ekip üyesinin dosyasını izinsiz silmeyin.
- **Yanlışlıkla stage etme:** `git restore --staged dosya` ile yalnızca stage'den çıkarın.

## 6. Pull Request inceleme ve birleştirme

1. PR açan kişi değişiklikleri ve test sonucunu açıklar.
2. Proje sorumlusu **Files changed** sekmesinden dosyaları inceler.
3. Gerekirse düzeltme ister; geliştirici aynı branch'e yeni commit gönderir.
4. Çakışma varsa ilgili geliştiriciyle çözülür ve yeniden test edilir.
5. Onaylanan PR `main` branch'ine merge edilir.
6. Herkes bir sonraki geliştirmeden önce yerel `main` branch'ini günceller.

> **Not:** Branch koruma kuralının gerçekten uygulandığı GitHub planı ve repository ayarlarında doğrulanmalıdır. Private repository'de bir kuralın kaydedilmiş olması tek başına uygulandığını kanıtlamaz.

## 7. GitHub Issues ve Projects ile görev takibi

Repository'nin **Issues** sekmesinde her özellik veya hata için bir Issue açın:

- **Başlık:** Yapılacak işin açık adı (ör. `OCR doğruluk testlerini tamamla`).
- **Açıklama:** Amaç, kapsam, kabul kriterleri ve test yöntemi.
- **Assignee:** İşi yapacak kişi.
- **Project:** `İlaç Takip Sistemi`.
- **Durum:** `Todo` → `In Progress` → `Done`.

Kod değişikliği için PR açarken açıklamaya `Closes #ISSUE_NUMARASI` yazabilirsiniz. PR varsayılan branch'e birleştirildiğinde uygun koşullarda ilgili Issue otomatik kapanır. İş tamamlanmadan Issue'yu kapatmayın.

### Önerilen görevler

| Görev | Sorumlu | Önerilen durum |
| --- | --- | --- |
| Python OCR ilk sürümü | Yakup | Done |
| Aile paneli ilk sürümü | Yaman | Done (ilk sürüm) |
| Yaşlı uygulaması geliştirme ve ilk PR | Hikmet | In Progress |
| Sesli okuma ve eşleştirme ilk PR | Joud | In Progress |
| Firebase/backend ilk PR | Tuana | In Progress |
| İki Flutter uygulamasının entegrasyonu | Hikmet + Yaman | Todo |
| Python OCR–Flutter entegrasyonu | Yakup + ilgili ekip üyeleri | Todo |
| Uçtan uca test ve erişilebilirlik | Tüm ekip | Todo |

Bu tablo planlama önerisidir; GitHub Issues ve Projects kayıtları ayrıca oluşturulmalıdır.

## 8. Ekip çalışma kuralları

1. **`main` branch'ine doğrudan push yapmayın.** Her değişiklik PR ile gelsin.
2. **Yeni özellik veya hata düzeltmesi için güncel `main` üzerinden yeni branch açın.** Açık PR üzerindeki düzeltmeler aynı branch'te yapılır.
3. **Başkasının kodunu habersiz silmeyin veya üzerine yazmayın.** Ortak dosya değişikliklerini PR'da açıkça belirtin.
4. **Şifre, token, servis hesabı anahtarı, `.env`, `.venv`, `build/` ve kişisel/gerçek hasta verilerini yüklemeyin.** `.gitignore` kurallarını kontrol edin.
5. **Küçük ve anlamlı commit'ler oluşturun.** Örnek: `OCR tarih ayristirma duzeltildi`.
6. **Test edilmemiş kodu tamamlandı diye işaretlemeyin.** PR'da yapılan testleri yazın.
7. **İki kişinin aynı dosyada çalışması gerekiyorsa önceden haberleşin.** Çakışma çözümünde kodları kaybetmemek için aceleyle `force push` yapmayın.
8. **İlaç bilgilerinin doğruluğunu kullanıcıya onaylatın.** OCR sonucundan otomatik ilaç/doz kararı vermeyin.

## 9. Sık karşılaşılan durumlar

**`nothing to commit, working tree clean`**: Kaydedilecek yeni değişiklik yoktur. Kodlar daha önce commit edilmiş olabilir veya yanlış klasörde olabilirsiniz.

**`Everything up-to-date`**: GitHub'a gönderilecek yeni commit yoktur.

**`fatal: not a git repository`**: Terminali repository klasöründe açın (`cd ilac_takip_uygulamasi`).

**`rejected (non-fast-forward)`**: Uzak branch'te sizde olmayan commit'ler vardır. Önce `git fetch origin` ile durumu inceleyin; ekip arkadaşınızın commit'lerini ezmek için `--force` kullanmayın.

**Merge conflict**: İki geliştirme aynı satırları değiştirmiş olabilir. Çakışan dosyaları dikkatlice karşılaştırın, doğru kodu koruyun ve test edin. Emin değilseniz PR'ı birleştirmeden yardım isteyin.

**Kod GitHub'da var ama `main` içinde yok**: Kod yalnızca geliştirme branch'ine push edilmiş olabilir. PR açılması ve merge edilmesi gerekir.

---

## 📍 Geliştirme durumu

- [x] Ortak GitHub repository ve ekip branch'leri
- [x] Python OCR prototipinin `main` branch'ine alınması (PR #1)
- [x] Aile panelinin ilk çalışmasının repository'de bulunması
- [x] GitHub Projects panosunun oluşturulması
- [ ] Hikmet, Joud ve Tuana çalışmalarının PR üzerinden incelenmesi
- [ ] Flutter modüllerinin tek uygulamada birleştirilmesi
- [ ] OCR, sesli okuma ve Firebase entegrasyonları
- [ ] Uçtan uca testler ve erişilebilirlik doğrulaması

**Son güncelleme:** 12 Kasım 2026
