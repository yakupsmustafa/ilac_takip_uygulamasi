# İlaç Dostum

İlaç Dostum, ilaç planını hazırlayan aile üyesiyle planı takip eden yaşlı bireyi aynı kayıtta buluşturan bir Flutter uygulamasıdır. Aile üyesi kutuyu tarayıp ilaca “Sabah hapım” gibi tanıdık bir ad verir. Yaşlı birey telefonunda yaklaşan saati görür, kutunun adını dinler ve ilacı aldığında kaydeder. Aile üyesi de kullanım geçmişini kendi panelinden izler.

**21 Aralık 2026 · Entegre sunum sürümü**
[Uygulama girişi](lib/main.dart) · [Veri modeli](DATA_MODEL.md) · [OCR deney sonuçları](ocr_python/OCR_DENEME_2026-12-13.md) · [Redmi test günlüğü](ANDROID_BILDIRIM_TESTI.md)

## Bir ilaç kartının yolculuğu

| Adım | Kullanıcının gördüğü | İlgili kod |
| --- | --- | --- |
| 1. Eşleştirme | Aile üyesi bir profil oluşturur ve tek kullanımlık kod üretir. Telefonda **Yaşlıyım** seçilerek kod girilir. Aynı profile yeni bir yaşlı oturumu bağlanırsa öncekinin erişimi sona erer. | [Oturum ekranları](lib/screens/auth) · [Aile servisi](lib/data/services/family_service.dart) |
| 2. Kutu tarama | Aile üyesi kameradan veya galeriden fotoğraf seçer. Ürün adı ve varsa son kullanma tarihi ayrı ayrı kontrol edilerek forma aktarılır. | [Üç adımlı form](lib/add_medication_screen.dart) · [OCR servisi](ocr_python/api.py) |
| 3. Planlama | Özel ad, kutudaki ad ve hatırlatma saatleri kaydedilir. Firestore değişiklikleri bağlı telefona iletir. | [İlaç kayıtları](lib/data/repositories/medications_repository.dart) · [Android plan servisi](android/app/src/main/kotlin/com/example/its/PlanService.kt) |
| 4. Erişilebilir kullanım | Ana ekranda profil adı, günün planı ve kırmızı acil durum kartı bulunur. Yazı boyutu ve yüksek kontrast ayarlanabilir. Tansiyon ve nabız kaydedilebilir. | [Yaşlı paneli](lib/modules/hikmet/screens) |
| 5. Sesli tanıma | **İlaç Adını Dinle** ekranında fotoğraf çekilir veya galeriden seçilir. Doğrulanabilen tek bir etkin kart varsa özel ad, aksi halde tanınan marka seslendirilir. **Tekrar dinle** aynı adı yeni tarama yapmadan okur. | [Sesli okuma ekranı](lib/modules/hikmet/screens/magnifier/magnifier_screen.dart) · [Eşleştirme](lib/modules/joud/features/drug_match) |
| 6. Takip | **SUSTUR** yalnızca alarmı durdurur. İlacın alındığı ayrıca kaydedilir. Aile paneli alınan, bekleyen, geciken ve atlanan dozları gösterir. | [Aile paneli](lib/family_panel_screen.dart) · [Alım kayıtları](lib/data/repositories/intake_repository.dart) |

## GitHub üzerinden nasıl çalıştık?

İlk aşamada beş ekip üyesi kendi modülünü ayrı bir dalda geliştirdi. Aile paneli deponun başlangıç kodunu oluşturdu. Modülleri ortak veri modeli ve tek giriş ekranı etrafında birleştirdik. Aşağıdaki bağlantılar doğrudan kod geçmişine gider.

| Ekip üyesi | Çalışma dalı | İlk katkı ve sorumluluk |
| --- | --- | --- |
| Yaman | `yaman-aile-paneli` | [Aile paneli, kartlar ve ekleme formu](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/57078f59b806d959ccd62aae837101c462630e21) |
| Yakup | `yakup-ocr` | [Python OCR ve tarih ayrıştırma](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/31049adced6de96b452751cb785f1945269adff9), modüllerin entegrasyonu |
| Tuana | `tuana-backend` | [Firebase bağlantısı](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/3ec2e592991003de5f0d519624ea9a744ba1172a), [modeller](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/782a28073194f50d2d95a16f3745bc63f234b82a), [veri erişimi](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/e1e49e8b9bd9ebe8c42a943a7aad10c32fd42a28) ve [kurallar](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/bf32cbfc39f8882c5ba5dd9ea5e332e5ad3da6a0) |
| Hikmet | `hikmet-arayuz` | [Yaşlı arayüzü, erişilebilirlik ve hatırlatmalar](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/248e2e1ff262ea5836c77cbc59a8879c51c3ff0e) |
| Joud | `joud-ses` | [Türkçe seslendirme, ilaç kataloğu ve eşleştirme](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/775eae723b07c418433d07bbd9485de2bb216185) |

- **12 Kasım** — İlk OCR modülü [PR #1](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/pull/1) ile, ortak çalışma rehberi [PR #3](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/pull/3) ile `main` dalına alındı.
- **13 Kasım** — [Veri modeli](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/9a6c180545d0619aa51f2b9cb8ac3dd0bcb4894c) ve [ekran bağlantı planı](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/b43a7ae3195494c2a0c877d7190b390d2d869208) yazıldı. Kimlik doğrulama, aileye katılım ve fotoğraf saklama ayrı değişikliklerle geliştirildi.
- **16–17 Kasım** — `integration/ilac-takip` dalında [Firebase altyapısı](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/d6ca8e804d23a574af8693634334ba9ff7c0b76c), [oturum yönlendirmesi](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/0fc02328f4b6e10a08bcd4357b48bf6bc8a2449c), [yaşlı arayüzü](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/27c2310d71589f8f4631ebaa7058ece46cb5417e) ve [sesli eşleştirme](https://github.com/yakupsmustafa/ilac_takip_uygulamasi/commit/8e889cc0a1fad9b7ce37ec12d7903522c48dab43) bir araya getirildi.
- **Aralık** — Kök Flutter uygulamasında iki panel aynı veri akışına bağlandı. Gerçek kutu fotoğrafları, dar ekranlar, kullanıcı geri bildirimi ve fiziksel telefondaki alarm denemeleriyle arayüz sadeleştirildi. Son denemede bilgisayar ve Redmi arasında USB olmadan OCR, tekrar dinleme ve kilitli alarm çalıştı.

[İlk Git çalışma rehberi](GELISTIRME_REHBERI.md) ve [entegrasyon planı](ENTEGRASYON_PLANI.md) süreç arşividir. Güncel uygulama depo kökünden çalıştırılır. `hikmet_flutter/` ve `joud_flutter/` bağımsız geliştirme çalışmalarını korur.

## Sonuçlar ve sınırlar

| Kontrol | Gözlem |
| --- | --- |
| Flutter | 97 test geçti. `flutter analyze --no-pub lib test` sorun bildirmedi. Web ve Android debug derlemeleri tamamlandı. |
| Python | [Tarih ayrıştırma modülünün iki testi](ocr_python/test_tarih.py) geçti. |
| OCR | Tek kutulu 27 görselin 23’ünde ilk öneri doğru marka ailesiydi. Dört görselde öneri çıkmadı. Aynı görseller geliştirme sırasında kullanıldı. Bu oran bağımsız bir doğruluk ölçümü değildir. |
| Son kullanma tarihi | Okunabilir damga bulunan iki örnekte ay ve yıl doğru ayrıştırıldı. Tarih arka yüzdeyse ön yüz fotoğrafı yeterli olmayabilir. |
| Fiziksel cihaz | Redmi Note 8, Android 11. Telefon kilitliyken ses duyuldu. USB’siz denemede ekran kapalı kaldı. Titreşim hissedilmedi. Hedef süre 30 saniye, tam otomatik süre doğrulanmadı. |

**Demo ortamı** bilgisayarda Firebase Emulator Suite ve Python OCR servisini kullanır. Kablosuz testte Redmi’nin erişim noktası ve ADB bağlantısı kullanıldı. Yeni planların ulaşması için bağlantı ve plan servisi gerekir. Android ayarlarından zorla durdurma, yeniden başlatma ve uzun süreli uyku sonrası kesintisiz çalışma doğrulanmadı.

**Kullanım sınırı** — OCR hatalı okuyabilir. Marka eşleşmesi ürünün dozunu veya ambalajını doğrulamaz. Uygulama tıbbi karar vermek için tasarlanmamıştır. Demoda örnek veriler kullanın.

## Yerel demoyu çalıştırma

Deneme ortamı Flutter 3.50.0, Dart 3.14.0, Python 3.11, Node.js, npm ve Java 21 kullandı. Android için SDK ve ADB gerekir. Aşağıdaki PowerShell komutlarını depo kökünde çalıştırın. İlk OCR açılışında EasyOCR model indirmesi zaman alabilir.

```powershell
git clone https://github.com/yakupsmustafa/ilac_takip_uygulamasi.git
cd ilac_takip_uygulamasi
flutter pub get
npm --prefix firebase_tests ci
python -m venv ocr_python/.venv
.\ocr_python\.venv\Scripts\python.exe -m pip install -r ocr_python/requirements.txt
```

**1. terminal** — Yerel kimlik doğrulama ve Firestore

```powershell
npx firebase-tools@15.39.0 emulators:start --only auth,firestore --project demo-ilac-takip
```

**2. terminal** — Emülatör hazır olduğunda boş demo için örnek veriyi bir kez yükleyin ve OCR servisini başlatın. Sonraki açılışlarda veri mevcutsa ilk iki satırı atlayın.

```powershell
$env:SEED_PROJECT_ID = 'demo-ilac-takip'
node firebase_tests/seed/seed_demo.js --presentation
.\ocr_python\.venv\Scripts\python.exe -m uvicorn api:app --app-dir ocr_python --host 127.0.0.1 --port 8765 --no-access-log
```

**3. terminal** — Aile paneli

```powershell
flutter build web --no-wasm-dry-run --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=127.0.0.1 --dart-define=OCR_URL=http://127.0.0.1:8765
python -m http.server 7357 --bind 127.0.0.1 --directory build/web
```

[Yerel paneli](http://localhost:7357/) açın. Örnek aile hesabı ve davet kodu ikinci terminalde gösterilir. Telefon olmadan iki paneli görmek için ikinci bir tarayıcı profili kullanabilirsiniz. Android alarmı için fiziksel cihaz gerekir.

**4. terminal** — USB hata ayıklama izni verilmiş tek Android cihazla

```powershell
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8080 tcp:8080
adb reverse tcp:8765 tcp:8765
flutter run --dart-define=USE_EMULATOR=true --dart-define=EMULATOR_HOST=127.0.0.1 --dart-define=OCR_URL=http://127.0.0.1:8765
```

Telefonda **Yaşlıyım** seçeneğini açın ve davet kodunu girin. Kod kullanılmışsa aile panelinde profil menüsünden yenisini oluşturun. Bildirim ve alarm izinlerini kontrol edin. Aile panelinden birkaç dakika sonraya bir test kartı ekleyin. Örnek kişisel ad denemesi için kutudaki resmî adı ve özel adı ayrı alanlara yazın.

## Testleri tekrarlama

```powershell
flutter test
flutter analyze lib test
.\ocr_python\.venv\Scripts\python.exe -B -m unittest discover -s ocr_python
```

[Firestore kural testleri](firebase_tests/rules) yerel kayıtları temizleyebildiği için ayrı bir test emülatöründe çalıştırılmalıdır. Yukarıdaki Flutter test sayısına dahil değildir.
