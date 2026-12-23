# İlaç Dostum · Redmi Note 8 bildirim testi

## Kablosuz sunum provası

USB çıkarıldı. Bilgisayar Redmi'nin kişisel erişim noktasına bağlıydı. Telefonda OCR ve Tekrar dinle kullanıcı tarafından doğrulandı. Yerel Firebase'e eklenen tek günlük TEST – Kablosuz alarmı 16.38.00'da başladı. Kullanıcı kilitliyken ses geldiğini ve ekranın kapalı kaldığını doğruladı. Servis 16.38.16'da durdu. Durma nedeni doğrulanmadı.

Android 11, MIUI V125, yerel Firebase ve USB üzerinden `com.example.its.demo`. Saatler telefonun yerel saatidir. Her denemede yalnızca aynı test kartının o güne ait saatleri kullanıldı. Gerçek ilaç kartı ve cihazın ses ayarları değiştirilmedi.

| Saat | Gözlem |
|---|---|
| 09.57 | Sistem bildirimi yayımladı. Kullanıcı yalnız kısa bir uyarı gördü. Ses ve titreşim algılanmadı. |
| 10.08 | Yeni alarm kanalı, özel ses ve titreşim dizisiyle denendi. Android iki kısa titreşim darbesi kaydetti. Kullanıcı ses ve titreşim algılamadı. |
| 10.13 | Önceki sürümde ekran kilitliydi. Ekran açıldı, ses ve hissedilir titreşim yoktu. |
| 10.19 | Redmi uyarlamasıyla uygulama sesi başlattı. Kullanıcı duydu. Titreşim isteği 5,7 saniye kayıtlı olsa da hissedilmedi. Ekran başlangıçta açıktı. |
| 10.20 | Uygulamadan bağımsız Android titreşim komutu üç saniye için çalıştırıldı. Kullanıcı titreşim hissetmedi. Donanım ya da sistem ayarı ayrımı yapılamadı. |
| 10.23 | Ekran kapalı ve kilitliydi. Bildirim geldi, ekran kilit korunarak açıldı. Android ses oynatımını başlattı ve kullanıcı sesi duydu. 5,7 saniyelik titreşim kaydı vardı ama hissedilmedi. Kontrolde bekleyen başka demo alarmı yoktu. |

## İlk denemelerde kullanılan sürüm

- `notification_service.dart` aynı dakikadaki hatırlatmaları tek bildirimde topluyor. Özel WAV sesi, alarm kanalı, titreşim ve tam ekran isteği kullanıyor. Ana sayfada saati gelen ilk bekleyen kayıt için ilaç listesine götüren sarı uyarı var.
- `MainActivity.kt` ve `DoseSignalReceiver.kt` ile Xiaomi ginkgo API 30 cihazında Android bildirimi etkinse doğrudan kısa bir ses ve titreşim başlatılıyor. Android sessiz modu, Rahatsız Etmeyin ve bildirim kanalı ayarları kontrol ediliyor. Diğer cihazlarda standart kanal kullanılıyor.
- Ana projede 94 Flutter testi geçti. `flutter analyze --no-pub lib test` temiz. Demo APK derlendi, imzası doğrulandı ve telefona kuruldu.

## İlk denemelerin sınırları

Ekran kilitliyken uzaktan eklenen 10.13 saati ilk kontrolde alarm listesinde yoktu. Uygulama tekrar açıldığında listeye geldi. Gösterilen sonuçlar telefonun önceden aldığı bugünkü saatler içindir. Yeniden başlatma, gün değişimi, uzun süreli uyku ve uygulama kapalıyken uzaktan güncelleme ayrıca sınanmalı. Sistem bildirim kaydı tek başına sesin duyulduğunu veya titreşimin hissedildiğini kanıtlamaz.

## Aile panelinden yeni plan denemesi

Android 8 ve üzerindeki yeni sürümde yaşlı oturumu açıldığında `PlanService` görünür bir bildirimle çalışır. İnternet bağlantısı ve çalışan servis, yeni kayıtların telefona ulaşması için gereklidir. Yerel testte USB bağlantısı ve Firebase emülatörü açık kalır. Telefonun aldığı bugünkü saatleri Android zamanlar.

1. Yaşlı ana ekranını açıp plan takibi bildirimini kontrol et.
2. Uygulama kartını son uygulamalardan kaldır ve ekranı kilitle.
3. Aile panelinden ayrı bir test kartı kaydet. Telefonu açmadan Android alarm listesini kontrol et.
4. Alarm başlayınca ses ve ekrandaki uyarının süresini kontrol et. SUSTUR yalnızca alarmı kapatır. İlaç alındı kaydı oluşturmaz.

Hedef süre 30 saniyedir. Tam ekran görünümü telefon izinlerine bağlıdır. Son uygulamalar listesini temizlemek, sistemin uygulama sürecini öldürmesi veya ayarlardan zorla durdurmak farklı durumlardır. Servis durunca yeni planlar alınamaz. Android 15 ve üzeri için veri eşitleme servislerinin çalışma süresi de sınırlıdır.

10.44 denemesinde uygulama son uygulamalarda yoktu ve ekran kilitliydi. Aile panelinden eklenen TEST – Kilit kartı Android alarm listesine ulaştı. 10.44.04'te bildirim ve ses oynatımı kayıtlıydı, ekran kapalı görünüyordu. Sesin kullanıcı tarafından duyulması, 30 saniyenin tamamı ve ekranın açık kalması doğrulanamadı.

16.27 denemesinde telefon kilitliyken yerel Firebase’e tek günlük TEST – Alarm kaydı eklendi. Android alarm listesinde bu saati gösterdi. 16.26.56'da ekran kapalı ve kilitliydi. Kullanıcı kilitliyken sesi duyduğunu ve kendisinin susturduğunu doğruladı. 16.27.24'te oynatma sürüyordu, 16.27.27'de durdu. Bu deneme otomatik kapanış süresini ölçmedi.
