# Hikmet Yaşlı Uygulaması - TalkBack ve Erişilebilirlik Test Kılavuzu

Bu belge, **Hikmet: Yaşlı Uygulaması**'nın Android TalkBack ekran okuyucusu ve erişilebilirlik standartları (**WCAG 2.1 AAA**) açısından nasıl test edildiğini ve doğrulanacağını açıklamaktadır.

---

## 1. Android Cihazda TalkBack'i Başlatma

Hikmet uygulamasını TalkBack ile test etmek için aşağıdaki adımlardan birini uygulayabilirsiniz:

### Yöntem A: Kısayol Tuşları (En Hızlı)
1. Telefonunuzun **Ses Açma** ve **Ses Kısma** tuşlarına aynı anda **3 saniye** boyunca basılı tutun.
2. TalkBack açıldığında ekran çevresinde yeşil bir odak çerçevesi belirecek ve cihaz sesli konuşmaya başlayacaktır.

### Yöntem B: Ayarlar Menüsü
1. Android telefonunuzda **Ayarlar** > **Erişilebilirlik (Accessibility)** bölümüne girin.
2. **TalkBack** (veya Android Ekran Okuyucu) seçeneğini bulun ve **Açık** konuma getirin.

---

## 2. TalkBack Temel Gezinme Hareketleri (Gestures)

| Hareket | Açıklama | Beklenen Davranış |
| :--- | :--- | :--- |
| **Tek Dokunuş (Explore by touch)** | Parmağınızı ekranda bir ögenin üzerine getirin | Öge yeşil çerçeveye alınır, adı ve amacı seslendirilir. Buton tetiklenmez. |
| **İki Kez Hızlı Dokunuş (Double Tap)** | Ekranın herhangi bir yerine hızlıca 2 kez dokunun | Odaklanmış buton veya kart tıklanır, sayfa açılır veya aksiyon gerçekleşir. |
| **İki Parmakla Kaydırma (Two-finger swipe)** | İki parmağı ekranda yukarı veya aşağı sürükleyin | Liste veya ekran sorunsuz şekilde aşağı/yukarı kayar. |
| **Sağa / Sola Kaydırma (Swipe right/left)** | Tek parmakla sağa veya sola hızlıca çekin | Bir sonraki veya bir önceki erişilebilir ögeye sırayla atlar. |

---

## 3. Adım Adım TalkBack Test Senaryoları

### Senaryo 1: Ana Sayfa Gezinmesi ve Selamlama
* **Test Adımı:** Uygulama açıldığında ekrana tek dokunuş yapın.
* **Beklenen TalkBack Çıktısı:**
  > *"Başlık: Hayırlı Günler, 10 Kasım Salı."*
* **Doğrulama:** `SemanticHeader` bileşeninin `header: true` özelliği sayesinde TalkBack bunu bir bölüm başlığı olarak anons eder.

### Senaryo 2: 112 Acil Durum Butonunun Doğrulanması
* **Test Adımı:** Kırmızı renkli "112 ACİL SERVİSİ ARA" kartına dokunun.
* **Beklenen TalkBack Çıktısı:**
  > *"Düğme: 112 Acil Servisi Doğrudan Ara. Hayati tehlike durumlarında ambulans çağırır. Etkinleştirmek için iki kez dokunun."*
* **Aksiyon:** Ekrana iki kez dokunulduğunda onay diyaloğu açılır ve arama başlatılır.

### Senaryo 3: İlaç Hatırlatıcısı ve Alındı Durumu
* **Test Adımı:** İlaçlar listesinde sabah tansiyon ilacına dokunun.
* **Beklenen TalkBack Çıktısı:**
  > *"08:30 saatinde Sabah Tansiyon İlacı. Doz: 1 Tablet, Aç karnına. Durum: Henüz Alınmadı."*
* **Aksiyon:** "İlaç Alındı (İçtim Yap)" butonuna çift dokunulduğunda:
  > *"Titreşim geri bildirimi verilir. Yeni Durum: İlaç Alındı, Tebrikler."*

### Senaryo 4: Tansiyon Ölçüm Girişi (Büyük Sayı Stepper)
* **Test Adımı:** Sağlık Takibim ekranındaki +5 arttırma butonuna dokunun.
* **Beklenen TalkBack Çıktısı:**
  > *"Düğme: Arttır. Büyük Tansiyon Değerini 5 birim yükseltir."*
* **Doğrulama:** Çift dokunulduğunda değer 120'den 125'e çıkar ve seslendirilir.

### Senaryo 5: Yüksek Kontrast ve Yazı Boyutu Değişimi
* **Test Adımı:** Ayarlar ekranından "Sarı - Siyah Kontrast" anahtarına çift dokunun.
* **Beklenen Davranış:** 
  > Tema anında saf siyah zemin üzerine saf sarı renge dönüşür. Kontrast oranı 19.5:1 değerine çıkarak kataraktlı bireyler için maksimum netliğe ulaşır.

---

## 4. Flutter Kodundaki Erişilebilirlik (Semantics) Standartları

Uygulamamızdaki tüm bileşenler Flutter'ın `Semantics` ağacına tam entegredir:

```dart
// Örnek: AccessibleButton bileşenindeki Semantics tanımı
Semantics(
  label: label,
  hint: '$label butonunu etkinleştirmek için iki kez dokunun',
  button: true,
  enabled: true,
  child: InkWell(
    onTap: () {
      HapticFeedback.mediumImpact(); // Titreşim geri bildirimi
      onPressed();
    },
    ...
  ),
);
```

1. **`button: true`**: TalkBack'in bu ögeyi bir düğme olarak tanımasını sağlar.
2. **`header: true`**: Başlıkları ekran okuyucu kullanıcısına "Başlık düzeyi" olarak aktarır.
3. **`ExcludeSemantics`**: Yalnızca süsleme amaçlı olan dekoratif çizgilere TalkBack'in takılmasını engeller.
4. **`HapticFeedback`**: Görme engelli bireyin dokunuşunun algılandığını hissetmesi için fiziksel titreşim sağlar.

---

## 5. WCAG 2.1 AAA Uyumluluk Kontrol Listesi

| Kriter | Standart Şartı | Hikmet Uygulamasındaki Karşılık | Durum |
| :--- | :--- | :--- | :--- |
| **1.4.3 Kontrast (Asgari)** | Minimum 4.5:1 | Metinlerde **15.2:1**, Sarı-Siyah modda **19.5:1** | ✅ GEÇTİ |
| **1.4.6 Gelişmiş Kontrast** | Minimum 7:1 | Tüm birincil metinler 12:1 üzerinde | ✅ GEÇTİ |
| **2.5.5 Hedef Boyutu** | En az 44 x 44 dp | Tüm butonlar en az **64 x 64 dp** | ✅ GEÇTİ |
| **1.3.1 Bilgi ve İlişkiler** | Başlık ve form yapısı | Semantics header ve label tanımlı | ✅ GEÇTİ |
| **Offline Bildirim** | İnternetsiz çalışma | `flutter_local_notifications` yerel alarmlar | ✅ GEÇTİ |

