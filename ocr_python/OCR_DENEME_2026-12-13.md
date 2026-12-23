# Kutu görselleriyle yerel deneme · 13 Aralık 2026

27 tek kutu görselinde ilk öneri 23 kez marka ailesiyle eşleşti (%85,2). Dördünde öneri yok. İki kutulu ayrı denemede yalnızca Leodex bulundu. Ürün dozu, ambalaj adedi, ruhsat durumu veya tam ürün varyantı bu ölçümle doğrulanmaz. Örneğin Nurofen Cold & Flu için Nurofen marka eşleşmesi sayıldı.

Görseller internetten erişilebilen fotoğraflar ve ürün görselleri. Aynı markanın farklı kırpımları da var. İlk turda 21 eşleşme, 2 yanlış aday ve 4 boş sonuç vardı. İki Theraflu görselinde ayrık Forte satırı, Tylol Hot görselinde açıklamadaki “gripal” kelimesi sorun çıkardı. Değişiklikler aynı OCR metinleriyle tekrar ölçüldü. Bu küçük veri seti geliştirmede kullanıldığından bağımsız doğruluk tahmini sağlamaz.

Gözle okunabilen iki SKT damgası [Parol](https://eylem.com/ilac/uploads/parol-tablet-yasaklandi-mi.JPG) için 07/2025 ve [Augmentin](https://duocgiasi.com/image/645dea4ec1c3cac8d05db3bc/original.jpg) için 08/2024 olarak okundu. Diğer 26 görselde etiketli tarih adayı çıkmadı. Bu 26 örnekte doğrulanabilir tarih etiketi olmadığı için SKT başarısına katılmadılar. İki damga genelleme için yetersiz. Çelişen tarihleri reddeden son ayrıştırıcıdaki değişiklikler metin testleriyle, Parol ayrıca yerel HTTP çağrısıyla sınandı.

Güncel ayrıştırıcıyla ikinci HTTP kontrolünde Augmentin için de `2024-08` ve `anahtar` döndü. Parol için ayrıca Flutter web ekranında 07/2025 ve geçmiş tarih uyarısı görüldü.

## Tekrar ölçüm

Yerel servis 127.0.0.1 üzerinde 8765 portunda çalışırken proje kökünde `dart ocr_python/eval_brands.dart` çalıştırılır. Girdiler `ocr_python/images/<kimlik>.json` dosyalarındaki /ocr çıktılarıdır. Görseller ve ham veriler Git dışında tutulur. Aynı testi yeniden üretmek için her kaynak JPEG veya PNG olarak /ocr adresine application/octet-stream ile ayrı ayrı gönderilir ve yanıt aynı kimlikli JSON dosyasına yazılır. Bağlantıların erişilebilirliği zamanla değişebilir. Ölçüm web katalog verisiyle Dart metin eşleştiricisini, aktif markaları ve aday puan eşiğini kullanır. Barkod ve paket seçimi ölçülmedi. Uygulamada manuel onay zorunludur.

| Kaynak ve kimlik | Görülen marka | İlk metin adayı |
|---|---|---|
| [aferin](https://habergazetesicomtr.teimg.com/habergazetesi-com-tr/uploads/2024/03/aferin.PNG) | A-ferin | A-ferin |
| [aferin2](https://store.donanimhaber.com/fe/e7/c7/fee7c7d9bbb44c0fe9ee98dcd115f3f8.JPG) | A-ferin | A-ferin |
| [apranax](https://www.newsfindy.com/images/haber/apranax-nedir-ne-icin-kullanilir-dozu-ve-yan-etkileri-155316-20240710.jpg) | Apranax | Apranax |
| [arveles](https://cdn.karar.com/news/1635241.jpg) | Arveles | Arveles |
| [augmentin](https://duocgiasi.com/image/645dea4ec1c3cac8d05db3bc/original.jpg) | Augmentin | Augmentin |
| [buscopan](https://app.psp.ge/media/catalog/product/cache/42af9c00153a725a54afd0b4cc1e9364/9/7/9778_3.jpg) | Buscopan | Buscopan |
| [calpol](https://ilac101.com/files/ilac/calpol-120-mg-150-ml-suspansiyon-2172.jpg) | Calpol | Calpol |
| [coraspin](https://cdn.karar.com/news/1650211.jpg) | Coraspin | Coraspin |
| [dexday](https://static.daktilo.com/sites/1399/uploads/2023/07/04/large/ekran-resmi-2023-07-04-140629-1688468806.png) | Dexday | Dexday |
| [dolorex](https://tavsiyemiz.com/images/1814166971804556.jpg) | Dolorex | Dolorex |
| [dolven2](https://www.newsfindy.com/images/haber/dolven-tablet-ne-icin-kullanilir-dolven-tablet-nasil-kullanilir-145708-20231229.jpg) | Dolven | Dolven |
| [gribex](https://cdn.olaymedya.com/news/84378.jpg) | Gribex | — |
| [gribex2](https://www.nobel.com.tr/cmsfiles/turkey/products/gribex-cold-flu-200-mg-30-mg-4-mg-film-kapli-tablet.png?v=11) | Gribex | — |
| [katarin](https://www.yerlituket.com/images/product/katarin-250-mg-30-kapsul.jpg) | Katarin | — |
| [majezik](https://cf.kizlarsoruyor.com/q12043751/f53c3240-0894-415e-85c0-9b8f3d9b38bd.jpg) | Majezik | Majezik |
| [minoset](https://galeri8.uludagsozluk.com/406/minoset_555327.jpg) | Minoset | Minoset |
| [nexium](https://cdn.salla.sa/DGwgdv/d97ac2cb-fc8b-4e6f-8102-159e1da762f0-1000x1000-1RNzTjwJ3iBYb1R3xXmOzv45iZvUnCt3SsoFTK54.png) | Nexium | Nexium |
| [nurofen](https://cdn.yeniakit.com.tr/images/news/625/nurofen-cold-flu-nedir-grip-belirtilerine-etkisi-h1756802929-c464d7.jpg) | Nurofen | Nurofen |
| [nurofen2](https://cf.kizlarsoruyor.com/q12667917/5a8254c6-a108-46b2-a952-358ff61e4156.jpg) | Leodex + Nurofen | Yalnız Leodex |
| [panadol](https://www.bestdrug.org/panadol-500mg_l.jpg) | Panadol | Panadol |
| [panadol2](https://s.kusuriexpress.com/image/cache/catalog/product-images/Panadol_500mg_24Tab_01-1500x1500.jpg) | Panadol | Panadol |
| [parol](https://eylem.com/ilac/uploads/parol-tablet-yasaklandi-mi.JPG) | Parol | Parol |
| [theraflu](https://eylem.com/ilac/uploads/theraflu-forte-2022-fiyati.jpg) | Theraflu Forte | Theraflu Forte |
| [theraflu2](https://cf.kizlarsoruyor.com/q6901620/op/b1b4529b-dcfb-4c0d-9021-222999838df5.jpg) | Theraflu Forte | Theraflu Forte |
| [tylol](https://cf.kizlarsoruyor.com/q6901620/op/8a57f425-4ebf-4bb5-ad63-69eeec27050a.jpg) | Tylol Hot | — |
| [tylol2](https://www.cphi-online.com/product/tylol-paracetamol-500-mg-tablet/resim-27.png) | Tylol | Tylol |
| [vermidon](https://i.imgur.com/JfQ6rUq.png) | Vermidon | Vermidon |
| [vermidon2](https://galeri14.uludagsozluk.com/876/vermidon_1133627_m.jpg) | Vermidon | Vermidon |
