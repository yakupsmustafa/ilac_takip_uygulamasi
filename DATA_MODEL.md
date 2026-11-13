# Veri Modeli (Firestore)

> **Ekip sözleşmesi.** Firestore'a yazan veya okuyan her kod bu dokümandaki alan adlarını ve biçimleri kullanır.
> Yeni bir alan gerekiyorsa veya bir alanın değişmesi gerekiyorsa önce Tuana'ya haber verin; doküman güncellenir, sonra kod yazılır.
>
> Sorumlu: Tuana (backend, veri tabanı, güvenlik) · Firebase projesi: `ilac-takip-46e1d` · Konum: `eur3` (Avrupa)

## 1. Genel kurallar

| Konu | Kural | Örnek |
| --- | --- | --- |
| Alan adları | İngilizce, `camelCase` | `customName`, `takenAt` |
| Seçenek (enum) değerleri | Küçük harf, Türkçe karaktersiz kod; ekranda Türkçe etiket gösterilir | `ogle` → "Öğle" |
| An (zaman damgası) | Firestore `Timestamp` | `takenAt`, `createdAt` |
| Takvim günü | `"YYYY-MM-DD"` metni | `"2026-11-13"` |
| Saat | 24 saatlik `"HH:mm"` metni | `"08:30"` |
| Son kullanma tarihi | Ay hassasiyetinde `"YYYY-MM"` metni (o ayın sonuna kadar geçerli) | `"2027-12"` → ekranda "12/2027" |
| Saat dilimi | Bütün günler ve saatler Türkiye saatine (`Europe/Istanbul`) göredir | |
| Belge kimlikleri | Aksi yazmadıkça Firestore'un otomatik kimliği | |
| Boş değer | Bilinmeyen isteğe bağlı alanlar `null` yazılır veya hiç yazılmaz | `barcode: null` |

## 2. Genel yapı

```text
users/{uid}                                  Kullanıcı profili (aile üyesi veya yaşlı)
families/{familyId}                          Bir yaşlının bakım grubu (1 aile = 1 yaşlı)
  ├─ medications/{medicationId}              İlaçlar (ilaç kartı)
  ├─ medicationPhotos/{medicationId}         İlaç kutusunun küçültülmüş fotoğrafı
  ├─ schedules/{scheduleId}                  İlaç saatleri (her saat ayrı belge)
  ├─ intakeLogs/{scheduleId}_{YYYY-MM-DD}    Alım kayıtları ("aldım")
  ├─ emergencyContacts/{contactId}           Acil durum kişileri
  └─ healthRecords/{recordId}                Tansiyon, nabız, şeker ölçümleri
inviteCodes/{code}                           Davet kodları (yaşlıyı veya yeni aile üyesini bağlamak için)
```

**Neden her şey ailenin altında?** Güvenlik kuralı tek cümleye iner: "Bu ailenin üyesiysen altındaki verileri görebilirsin." Sorgularda ayrıca aile filtresi yazmaya gerek kalmaz.

**Bir kişi birden fazla yaşlıyı takip edebilir:** Aile üyesinin `users` belgesindeki `familyIds` listesi takip ettiği bütün aileleri tutar. Ekran, seçili ailenin kimliğiyle çalışır.

## 3. Koleksiyonlar

### 3.1 `users/{uid}`

Belge kimliği = Firebase Authentication `uid`.

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `role` | `"family"` \| `"elder"` | ✔ | Aile üyesi (e-posta/şifre ile giriş) veya yaşlı (davet koduyla, anonim giriş) |
| `displayName` | string | ✔ | Ekranda görünen ad |
| `email` | string | | Sadece aile üyelerinde |
| `familyIds` | string[] | ✔ | Aile üyesi: takip ettiği aileler. Yaşlı: tek elemanlı liste |
| `createdAt` | Timestamp | ✔ | |

```json
{
  "role": "family",
  "displayName": "Ahmet Yılmaz",
  "email": "ahmet@example.com",
  "familyIds": ["fam_8sKd2"],
  "createdAt": "<Timestamp>"
}
```

### 3.2 `families/{familyId}`

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `elderName` | string | ✔ | Yaşlının adı (ör. "Fatma Yılmaz") |
| `elderUid` | string \| null | ✔ | Yaşlının telefonu davet koduyla bağlanınca dolar; o zamana kadar `null` |
| `memberUids` | string[] | ✔ | Bu yaşlıyı takip eden aile üyeleri |
| `createdBy` | string | ✔ | Aileyi oluşturan aile üyesinin `uid`'si |
| `createdAt` | Timestamp | ✔ | |
| `joinedWithCode` | string | | Son kullanılan davet kodu. Güvenlik kuralı, katılma işleminde kodun aynı işlemde gerçekten kullanıldığını bu alan üzerinden kontrol eder; ekranlar kullanmaz |

### 3.3 `families/{familyId}/medications/{medicationId}` — İlaç kartı

Yaman'ın, Hikmet'in ve Joud'un ilaç alanlarının birleşimidir (eşleştirme tablosu: bölüm 5).

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `customName` | string | ✔ | Kullanıcının verdiği ad (ör. "Sabah Tansiyon İlacı") |
| `officialName` | string \| null | | Resmî ürün adı; TİTCK listesiyle eşleşince dolar (ör. "CO-DIOVAN 160/12,5 MG ...") |
| `barcode` | string \| null | | 13 haneli barkod (TİTCK listesi / karekod) |
| `activeIngredient` | string \| null | | Etken madde |
| `purpose` | string \| null | | Ne için kullanıldığı (ör. "Tansiyon için") |
| `dosage` | string \| null | | Doz (ör. "1 tablet") |
| `mealRelation` | `"ac"` \| `"tok"` \| `"farketmez"` \| null | | Aç / tok karnına |
| `colorTag` | `"kirmizi"` \| `"mavi"` \| `"sari"` \| `"yesil"` \| `"beyaz"` \| `"mor"` \| null | | Karışıklığı önlemek için kutu rengi |
| `pillShape` | `"yuvarlak"` \| `"kapsul"` \| `"surup"` \| `"damla"` \| `"diger"` \| null | | İlacın biçimi |
| `visualDescription` | string \| null | | Görünüm tarifi (ör. "Kırmızı-beyaz kutudaki küçük pembe hap") |
| `expiryMonth` | string \| null | | Son kullanma ayı, `"YYYY-MM"` |
| `photoPath` | string \| null | | Fotoğraf varsa `"medicationPhotos/{medicationId}"` (bkz. 3.9). Yalnızca `MedicationPhotoRepository` yazar. |
| `notifyFamilyOnTaken` | bool | ✔ | Alındığında aileye haber verilsin mi (varsayılan `false`) |
| `note` | string \| null | | Serbest not |
| `active` | bool | ✔ | İlaç kullanılmaya devam ediyor mu (silmek yerine pasifleştirilebilir) |
| `createdBy` | string | ✔ | Ekleyenin `uid`'si (yaşlı veya aile üyesi) |
| `createdAt` | Timestamp | ✔ | |
| `updatedAt` | Timestamp | ✔ | |

> Yaman'ın formundaki "Kullanım notu" (`usageNote`) iki alana ayrılır: aç/tok bilgisi `mealRelation`'a, kalan metin `note`'a yazılır.

```json
{
  "customName": "Sabah Tansiyon İlacı",
  "officialName": "CO-DIOVAN 160/12,5 MG FILM KAPLI TABLET",
  "barcode": "8699504091234",
  "activeIngredient": "valsartan, hidroklorotiyazid",
  "purpose": "Tansiyon için",
  "dosage": "1 tablet",
  "mealRelation": "ac",
  "colorTag": "kirmizi",
  "pillShape": "yuvarlak",
  "visualDescription": "Kırmızı-beyaz kutudaki küçük pembe hap",
  "expiryMonth": "2028-12",
  "photoPath": null,
  "notifyFamilyOnTaken": true,
  "note": null,
  "active": true,
  "createdBy": "uid_ahmet",
  "createdAt": "<Timestamp>",
  "updatedAt": "<Timestamp>"
}
```

### 3.4 `families/{familyId}/schedules/{scheduleId}` — İlaç saatleri

**Her saat ayrı bir belgedir.** Günde iki kez alınan ilacın iki `schedule` belgesi olur. Böylece her saat için ayrı bildirim kurulur ve her saatin alım kaydı ayrı tutulur.

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `medicationId` | string | ✔ | Hangi ilaç |
| `time` | string `"HH:mm"` | ✔ | İlaç saati (ör. `"08:30"`) |
| `timeSlot` | `"sabah"` \| `"ogle"` \| `"aksam"` \| `"gece"` | ✔ | Vakit etiketi (ekranda gruplamak için) |
| `daysOfWeek` | int[] | ✔ | Haftanın günleri, 1 = Pazartesi … 7 = Pazar. Boş liste = her gün |
| `startDate` | string `"YYYY-MM-DD"` | ✔ | Başlangıç günü |
| `endDate` | string \| null | | Bitiş günü (süresiz ise `null`) |
| `active` | bool | ✔ | |
| `createdAt` | Timestamp | ✔ | |

`timeSlot` önerilen aralıklar: sabah 05:00–10:59, öğle 11:00–15:59, akşam 16:00–20:59, gece 21:00–04:59.

```json
{
  "medicationId": "med_3Ja9",
  "time": "08:30",
  "timeSlot": "sabah",
  "daysOfWeek": [],
  "startDate": "2026-11-13",
  "endDate": null,
  "active": true,
  "createdAt": "<Timestamp>"
}
```

### 3.5 `families/{familyId}/intakeLogs/{scheduleId}_{YYYY-MM-DD}` — Alım kayıtları

**Belge kimliği sabittir:** `{scheduleId}_{tarih}`, ör. `sch_7Hq2_2026-11-13`. Bu sayede aynı saatin aynı gün için **tek bir kaydı** olur; "aldım"a iki kez basılsa da ikinci bir kayıt oluşmaz (doz kilidi).

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `medicationId` | string | ✔ | |
| `scheduleId` | string | ✔ | |
| `medicationName` | string | ✔ | Kayıt anındaki `customName` (ilaç sonradan silinse de geçmişte görünsün diye) |
| `scheduledDate` | string `"YYYY-MM-DD"` | ✔ | Hangi günün dozu |
| `scheduledTime` | string `"HH:mm"` | ✔ | Hangi saatin dozu |
| `status` | `"taken"` \| `"skipped"` | ✔ | Alındı / bilerek atlandı |
| `takenAt` | Timestamp | ✔ | İşaretlendiği an |
| `recordedBy` | string | ✔ | İşaretleyenin `uid`'si |
| `source` | `"elder"` \| `"family"` | ✔ | Yaşlı mı işaretledi, aile mi |

**"Alınmadı" (kaçırıldı) durumu kaydedilmez, hesaplanır:** İlaç saatinin üzerinden **30 dakika** geçmiş ve o saat/gün için kayıt yoksa ekran "alınmadı" gösterir. "Bugün alındı mı?" bilgisi de bu kayıtlardan hesaplanır; ilaç belgesinde tutulmaz.

```json
{
  "medicationId": "med_3Ja9",
  "scheduleId": "sch_7Hq2",
  "medicationName": "Sabah Tansiyon İlacı",
  "scheduledDate": "2026-11-13",
  "scheduledTime": "08:30",
  "status": "taken",
  "takenAt": "<Timestamp>",
  "recordedBy": "uid_fatma",
  "source": "elder"
}
```

### 3.6 `families/{familyId}/emergencyContacts/{contactId}` — Acil durum kişileri

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `name` | string | ✔ | Ad soyad |
| `relationship` | string | ✔ | Yakınlık (ör. "Oğlum", "Komşu", "Doktor") |
| `phoneNumber` | string | ✔ | Telefon numarası, rakamlarla (ör. `"05XXXXXXXXX"`) |
| `isPrimary` | bool | ✔ | Öncelikli kişi mi |
| `createdAt` | Timestamp | ✔ | |

### 3.7 `families/{familyId}/healthRecords/{recordId}` — Sağlık ölçümleri

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `measuredAt` | Timestamp | ✔ | Ölçüm anı |
| `systolic` | int | | Büyük tansiyon (mmHg) |
| `diastolic` | int | | Küçük tansiyon (mmHg) |
| `pulse` | int | | Nabız (atım/dk) |
| `bloodSugar` | int | | Kan şekeri (mg/dL) |
| `note` | string \| null | | Not (ör. "Sabah aç karna") |
| `recordedBy` | string | ✔ | Kaydedenin `uid`'si |

### 3.8 `inviteCodes/{code}` — Davet kodları

Belge kimliği = koddur: 6 karakter, karışıklık yaratan karakterler (`0, O, 1, I, L`) kullanılmaz (ör. `"K7M2QX"`).

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `familyId` | string | ✔ | Hangi aileye davet |
| `elderName` | string | ✔ | Yaşlının adı. Yaşlının telefonu bağlanmadan önce aile kaydını okuyamaz (güvenlik kuralı); adını koddan öğrenir |
| `type` | `"elder"` \| `"member"` | ✔ | Yaşlının telefonunu bağlamak için mi, yeni aile üyesi için mi |
| `createdBy` | string | ✔ | Kodu üreten aile üyesi |
| `createdAt` | Timestamp | ✔ | |
| `expiresAt` | Timestamp | ✔ | Üretildikten **24 saat** sonra |
| `usedBy` | string \| null | ✔ | Kodu kullanan; kullanılmadıysa `null` (**tek kullanımlık**) |
| `usedAt` | Timestamp \| null | ✔ | |

**Akış:**
1. Aile üyesi e-posta/şifre ile kayıt olur, "Yaşlı ekle" der → `families` belgesi ve `type: "elder"` davet kodu oluşur.
2. Yaşlının telefonunda uygulama açılır, "Yaşlıyım" seçilir, kod girilir → telefon anonim giriş yapar, `families.elderUid` ve `users/{uid}` (`role: "elder"`) yazılır, kod kullanıldı olarak işaretlenir.
3. Başka bir aile üyesi eklemek için `type: "member"` kodu üretilir; yeni üye kendi hesabıyla giriş yapıp kodu girer → `memberUids` listesine eklenir.

### 3.9 `families/{familyId}/medicationPhotos/{medicationId}` — İlaç fotoğrafları

Belge kimliği = ilacın kimliğidir (her ilacın en fazla bir fotoğrafı olur). Fotoğraf, ilaç listesi her yüklendiğinde boşuna inmesin diye ilaç belgesinde değil, bu ayrı belgede tutulur. Firebase Storage kullanılmaz; bu sayede proje kart gerektirmeyen ücretsiz Spark planında kalır.

| Alan | Tür | Zorunlu | Açıklama |
| --- | --- | --- | --- |
| `data` | Bytes | ✔ | Fotoğrafın kendisi (base64 metin değil, ham bayt; en fazla 700 KB) |
| `contentType` | string | ✔ | `"image/jpeg"` (uygulama her zaman JPEG yazar) veya `"image/png"` |
| `sizeBytes` | int | ✔ | `data` boyutu |
| `width`, `height` | int | | Piksel boyutu |
| `updatedBy` | string | ✔ | Son değiştirenin `uid`'si |
| `updatedAt` | Timestamp | ✔ | Sunucu saati |

- **Küçültme:** Telefonda yapılır. Uzun kenar en fazla 800 piksel olur ve hedef boyut yaklaşık 300 KB'tır. Saydam PNG beyaz zemine oturtulur. Zaten küçük olan JPEG olduğu gibi kaydedilir.
- **Kaydetme ve silme:** Fotoğraf belgesi ve ilacın `photoPath` alanı tek işlemde yazılır veya silinir. İlaç silinince fotoğrafı da silinir.
- **Ekranlardan kullanım:** `MedicationPhotoRepository.savePhoto(...)`, `getPhotoBytes(...)` (→ `Image.memory`), `watchPhoto(...)`, `deletePhoto(...)`.

## 4. Kim neyi yapabilir? (güvenlik kurallarının özeti)

| Veri | Aile üyesi (`memberUids` içinde) | Yaşlı (`elderUid`) | Başkası |
| --- | --- | --- | --- |
| `families/{id}` | Okur, günceller | Okur | ✘ |
| `medications`, `schedules` | Okur, ekler, günceller, siler | Okur, ekler, günceller; "sil" düğmesi kaydı silmez, `active: false` yapar (yanlışlıkla silmeye karşı) | ✘ |
| `intakeLogs` | Okur, ekler, günceller, siler (geri alma) | Okur, ekler, günceller; yalnızca kendi işaretlemesini geri alır (siler) | ✘ |
| `medicationPhotos`, `emergencyContacts`, `healthRecords` | Okur, ekler, günceller, siler | Okur, ekler, günceller, siler | ✘ |
| `users/{uid}` | Sadece kendi belgesi | Sadece kendi belgesi | ✘ |
| `inviteCodes/{code}` | Üretir; kendi ailesinin kodlarını listeler | Kodu bilerek okur ve tek seferlik kullanır | Listeleyemez |

Kurallar `firestore.rules` dosyasındadır ve `firebase_tests/` altındaki otomatik testlerle denenir.

### 4.1 Alan doğrulamaları

Her yazmada belgenin son hâli kontrol edilir. Kurala uymayan yazma `permission-denied` hatasıyla reddedilir. Aynı sınırlar model sınıflarının `toMap()` metodunda da vardır; böylece uygulama hatalı veriyi göndermeden önce Türkçe bir hata verir.

- **Genel:** Yalnızca bölüm 3'teki alanlar yazılabilir. Kod alanları yalnızca listedeki değerleri alır. Zaman damgaları sunucu saatidir (`createdAt`, `updatedAt`, `takenAt`).
- **medications:** `customName` boş olamaz ve en fazla 100 karakterdir. Diğer metinler en fazla 50–300 karakter, `note` en fazla 1000 karakterdir. `expiryMonth` `YYYY-MM` biçimindedir. Oluşturan kişi kendisidir ve `createdBy`/`createdAt` sonradan değişmez. Her güncellemede `updatedAt` yenilenir.
- **schedules:** `time` `SS:dd` biçimindedir. `daysOfWeek` boş liste (her gün) ya da tekrarsız 1–7 değerlerinden oluşur. `endDate` `startDate`'ten önce olamaz. İlaç var olmalıdır. Sonradan yalnızca `active`, `daysOfWeek` ve `endDate` değişir. Saat değişirse eski belge kapatılır, yenisi açılır.
- **intakeLogs:** Belge kimliği `{scheduleId}_{scheduledDate}` olmalıdır. `recordedBy` işaretleyen kişinin kendisidir. `source` rolüyle uyumludur: yaşlı → `elder`, aile → `family`. **Doz kilidi:** "alındı" kaydı değiştirilemez; yalnızca "atlandı" kaydı "alındı"ya çevrilebilir.
- **emergencyContacts:** `name` boş olamaz (en fazla 100 karakter). `relationship` en fazla 50 karakterdir. `phoneNumber` yalnızca rakamlardan oluşur (başta `+` olabilir) ve 7–15 hanedir.
- **medicationPhotos:** `data` ham bayttır, boş olamaz, en fazla 700 KB'tır ve `sizeBytes` ile uyuşur. Fotoğraf yalnızca var olan bir ilaca eklenir. `updatedBy` kaydeden kişidir. İlaçtaki `photoPath` yalnızca `null` veya `medicationPhotos/{kendi kimliği}` olabilir.
- **healthRecords:** En az bir değer girilir. Tansiyonun iki değeri birlikte girilir ve büyük değer küçükten büyüktür. Değerler tam sayıdır ve şu aralıklarda olmalıdır: büyük tansiyon 50–300, küçük tansiyon 30–200, nabız 20–250, şeker 20–800 (`HealthRecord.systolicRange` vb.). `measuredAt` ileri bir tarih olamaz. `recordedBy` kaydeden kişidir ve değişmez.

## 5. Mevcut kodlardan geçiş (eşleştirme tablosu)

| Yeni alan | Yaman (`lib/medication_model.dart`) | Hikmet (`MedicationReminder`) | Joud (`Drug`) |
| --- | --- | --- | --- |
| `customName` | `customName` | `name` | — |
| `officialName` | `officialName` | — | `name` |
| `barcode` | — | — | `barcode` |
| `activeIngredient` | — | — | `activeIngredient` |
| `purpose` | — | `purpose` | — |
| `dosage` | — | `dosage` | — |
| `mealRelation` + `note` | `usageNote` ("Tok Karnına" vb.) | `mealRelation` | — |
| `colorTag` | — | `colorTag` | — |
| `pillShape` | — | `pillShape` | — |
| `visualDescription` | — | `visualDescription` | — |
| `expiryMonth` (`"YYYY-MM"`) | `expiryDate` (`"MM/YYYY"`) | `expiryDate` (DateTime) | — |
| `photoPath` + `medicationPhotos` belgesi | `imageBase64` (artık ayrı belgede, ham bayt olarak) | — | — |
| `notifyFamilyOnTaken` | — | `notifyFamilyOnTaken` | — |
| `schedules` belgeleri | `times` listesi (her eleman → 1 belge) | `hour`, `minute`, `timeSlot` (1 hatırlatma → 1 belge) | — |
| `intakeLogs` belgeleri | `isTakenToday`, `history` (`UsageLog`: `scheduledTime` → `scheduledTime`, `actionTime`/`timestamp` → `takenAt`, `isTaken` → `status`) | `isTaken`, `takenAt` | — |
| `emergencyContacts` | — | `EmergencyContact` (`name`, `relationship`, `phoneNumber`, `isPrimary`) | — |
| `healthRecords` | — | `HealthRecord` (`systolic`, `diastolic`, `pulse`, `bloodSugar`, `note`, `timestamp` → `measuredAt`) | — |

Joud'un `Drug` modelindeki `brand`, `atcCode`, `company` ve `suspended` alanları ilaç kartına kaydedilmez; bunlar telefondaki TİTCK listesinde zaten bulunur ve eşleştirme için orada kullanılır. Gerekirse `barcode` üzerinden listeden okunabilir.

Bu geçişi her ekip üyesi kendi ekranında yapmak zorunda kalmasın diye Tuana, `lib/data/` altında hazır model sınıfları ve veri işlemleri (repository) yazacak. Ekranlar Firestore'a doğrudan değil, bu sınıflar üzerinden erişecek.

## 6. Firestore'da tutulmayanlar

| Veri | Nerede tutulur | Sorumlu |
| --- | --- | --- |
| Uygulama ayarları (yazı boyutu, yüksek kontrast, sesli okuma açık/kapalı) | Telefonda (`shared_preferences`) | Hikmet |
| TİTCK ilaç listesi | Telefonda SQLite (`assets/db/drugs.db`) | Joud |
| Yerel bildirimler | Telefonda (`flutter_local_notifications`), `schedules` belgelerinden kurulur | Hikmet |

## 7. Kişisel veriler

- Sadece uygulamanın çalışması için gereken veriler tutulur; T.C. kimlik numarası, adres gibi bilgiler **tutulmaz**.
- Veriler yalnızca yaşlı ve yetki verdiği aile üyeleri tarafından görülebilir (bölüm 4).
- Bir aile silinirken altındaki bütün veriler (ilaçlar, saatler, kayıtlar, kişiler, ölçümler, fotoğraflar) de silinir. Firestore alt koleksiyonları kendiliğinden silmediği için bu işi `FamilyService` yapacak.
- Gerçek hasta verileri ve test sırasında oluşturulan veriler GitHub'a yüklenmez.

---

*Sürüm 1.3 · 13 Kasım 2026 (8. adım: ilaç fotoğrafları, bölüm 3.9) · Değişiklik önerileri için Tuana'ya yazın veya bu dosya üzerinde Pull Request açın.*
