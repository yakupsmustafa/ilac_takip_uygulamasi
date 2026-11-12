# Kullanıcı denemesi anketi (Joud)

Proje teklif formundaki hedef: **kullanıcı ve aile memnuniyeti, 5'li ölçekte
ortalama ≥ 4** (ön anket + kullanım sonrası anket).

## Dosyalar
| Dosya | Görev |
|---|---|
| `questions.py` | **Tüm sorular burada (tek kaynak).** Soru değişecekse sadece burası değişir. |
| `build_form_script.py` | `questions.py`'den Google Apps Script üretir |
| `anket_olustur.gs` | Google Forms'u otomatik oluşturan betik (üretilmiş dosya) |
| `analyze.py` | Google Forms yanıtlarını (CSV) analiz edip Türkçe rapor yazar |

## 1. Anketleri oluşturma (bir kez, ~2 dakika)
1. https://script.google.com → **Yeni proje**
2. `Kod.gs` içindekileri silin, `anket_olustur.gs` içeriğini yapıştırın, kaydedin (Ctrl+S).
3. Üstteki menüden **anketleriOlustur** fonksiyonunu seçip **▶ Çalıştır**.
4. İlk seferde Google izin ister: *İzinleri incele → hesabınız → Gelişmiş → (proje) adlı projeye git → İzin ver*.
5. **Yürütme günlüğü**nde iki anketin bağlantıları çıkar:
   - *Katılımcı bağlantısı* → katılımcılara/cihaza açılacak
   - *Düzenleme bağlantısı* → ekip için
   - *Yanıt tablosu* → Google E-Tablolar

Soru değiştirdiyseniz: `python tools/survey/build_form_script.py` → yeni `.gs`'i
yapıştırıp tekrar çalıştırın (yeni formlar oluşur, eskileri silmeyi unutmayın).

## 2. Deneme günü
- Her katılımcıya bir **kod** verin (K01, K02 …). **Ad-soyad yazılmaz.**
  Yaşlı kullanıcı ve onun aile üyesi farklı kod alır (ör. K01 ve K01-A).
- **Önce ön anket**, sonra uygulama denemesi, **en son son anket**.
  Son ankette **aynı kod** girilmeli; yoksa ön/son karşılaştırması yapılamaz.
- Yaşlı katılımcılar için ekip üyesi soruları **sesli okuyup** birlikte doldurur.
- Onam kutusu işaretlenmeden anket gönderilemez.

## 3. Analiz
1. Her anketin yanıt tablosunda: *Dosya → İndir → Virgülle ayrılmış değerler (.csv)*
2. Çalıştırın:
   ```bash
   .venv\Scripts\python tools/survey/analyze.py --on on_anket.csv --son son_anket.csv
   ```
3. Rapor `tools/survey/anket_raporu.md` dosyasına yazılır:
   memnuniyet hedefi, ön–son karşılaştırması, her ekip üyesinin bölümüne ait
   puanlar, okuma hızı tercihi ve açık uçlu cevaplar.

> Yanıt CSV'leri kişisel veri sayılabilir: depoya (Git) **eklemeyin**,
> proje sonunda silin.
