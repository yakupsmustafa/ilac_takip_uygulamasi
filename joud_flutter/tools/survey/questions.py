"""Kullanıcı denemesi anket soruları — TEK KAYNAK (Joud).

Hem Google Forms oluşturma betiği (build_form_script.py -> anket_olustur.gs)
hem de analiz betiği (analyze.py) soruları buradan okur. Soru metnini
değiştirmek gerekirse SADECE burayı değiştirin ve .gs dosyasını yeniden üretin;
aksi hâlde analiz, Google Forms'tan indirilen CSV sütunlarını bulamaz.

Proje teklif formuna göre:
- Ölçek: 5'li (Likert), hedef "kullanıcı ve aile memnuniyeti ortalaması ≥ 4"
- Ön anket (başlangıç durumu) + son anket (kullanım sonrası)
- Bilgilendirilmiş onam alınır; ad-soyad toplanmaz, katılımcı kodu kullanılır.
"""

PROJECT = "Yaşlılar İçin Sesli ve Görsel Akıllı İlaç Takip Sistemi"

AGREE = ("Kesinlikle katılmıyorum", "Kesinlikle katılıyorum")
FREQ = ("Hiçbir zaman", "Her zaman")
SATISFIED = ("Hiç memnun değilim", "Çok memnunum")
EASY = ("Çok zor", "Çok kolay")

ROLE_ELDERLY = "Yaşlı kullanıcı (ilacı kullanan kişi)"
ROLE_FAMILY = "Aile üyesi / bakım veren"

CONSENT_TEXT = (
    f"Bu anket, Selçuk Üniversitesi Teknoloji Fakültesi Bilgisayar Mühendisliği "
    f"Bölümü \"Topluma Hizmet Uygulamaları\" dersi kapsamında geliştirilen "
    f"\"{PROJECT}\" projesi için yapılmaktadır (Danışman: Prof. Dr. Nurettin Doğan).\n\n"
    "• Katılım tamamen gönüllüdür; istediğiniz an bırakabilirsiniz.\n"
    "• Adınız, telefonunuz veya adresiniz SORULMAZ. Size verilen katılımcı kodu "
    "(örn. K01) ile ön ve son anket eşleştirilir.\n"
    "• Cevaplar sadece proje ekibi tarafından görülür, sadece bu proje için "
    "kullanılır ve proje sonunda silinir.\n"
    "• Uygulama tıbbi tavsiye vermez; ilaç ve doz konusunda doktorunuza veya "
    "eczacınıza danışınız.\n\n"
    "Anketi ekip üyesi soruları sesli okuyarak sizinle birlikte doldurabilir."
)
CONSENT_CHOICE = ("Bilgilendirme metnini okudum / dinledim ve gönüllü olarak "
                  "katılmayı kabul ediyorum.")

# ---------------------------------------------------------------------------
# Soru türleri:
#   scale     : 1-5 ölçek, labels=(sol, sağ)
#   choice    : tek seçim, choices=[...]
#   checkbox  : çoklu seçim, choices=[...]
#   text      : kısa metin
#   paragraph : uzun metin
#   header    : soru değil, bölüm içi başlık/açıklama (analizde yok sayılır)
# section: "ortak" (herkes), "yasli" (sadece yaşlı), "aile" (sadece aile)
# key    : analizde kullanılan kısa ad. Ön ve son ankette AYNI key = karşılaştırılır.
# owner  : soruyu kimin bölümü ilgilendiriyor (raporu ekip üyelerine bölmek için)
# ---------------------------------------------------------------------------

def q(key, text, kind, section="ortak", labels=None, choices=None,
      required=True, owner="genel", help_text=""):
    return dict(key=key, text=text, kind=kind, section=section, labels=labels,
                choices=choices, required=required, owner=owner, help=help_text)


# Ön ve son ankette birebir tekrarlanan "sorun sıklığı" soruları (azalması beklenir)
PROBLEMS_ELDERLY = [
    q("sorun_unutma", "İlacımı almayı ne sıklıkla unuturum?", "scale", "yasli", FREQ),
    q("sorun_karistirma", "İlaçlarımın adını veya saatini ne sıklıkla karıştırırım?",
      "scale", "yasli", FREQ),
    q("sorun_okuyamama", "İlaç kutusundaki küçük yazıları ne sıklıkla okuyamam?",
      "scale", "yasli", FREQ),
    q("sorun_skt", "İlacın son kullanma tarihini ne sıklıkla kontrol edemem?",
      "scale", "yasli", FREQ),
]
PROBLEMS_FAMILY = [
    q("aile_endise", "Yakınımın ilaçlarını düzenli alıp almadığından ne sıklıkla "
      "endişe ederim?", "scale", "aile", FREQ),
    q("aile_takip_zor", "Yakınımın ilaç kullanımını uzaktan takip etmekte ne sıklıkla "
      "zorlanırım?", "scale", "aile", FREQ),
]

COMMON_HEAD = [
    q("kod", "Katılımcı kodu", "text",
      help_text="Ekip üyesinin size verdiği kod (örn. K01). Ön ve son ankette aynı olmalı."),
    q("rol", "Ankete hangi rolle katılıyorsunuz?", "choice",
      choices=[ROLE_ELDERLY, ROLE_FAMILY]),
]

PRE = {
    "title": "Akıllı İlaç Takip — Ön Anket (Kullanım Öncesi)",
    "description": "Uygulamayı denemeden ÖNCE doldurulur. Yaklaşık 3 dakika sürer.",
    "elderly": [
        q("yas", "Yaş aralığınız", "choice", "yasli",
          choices=["60-64", "65-69", "70-74", "75-79", "80 ve üzeri"]),
        q("ilac_sayisi", "Her gün kaç farklı ilaç kullanıyorsunuz?", "choice", "yasli",
          choices=["1", "2-3", "4-5", "6 ve üzeri"]),
        q("gozluk", "Okumak için gözlük kullanıyor musunuz?", "choice", "yasli",
          choices=["Evet, her zaman", "Bazen", "Hayır"]),
        q("telefon", "Akıllı telefonu ne sıklıkla kullanıyorsunuz?", "choice", "yasli",
          choices=["Her gün", "Haftada birkaç kez", "Nadiren", "Hiç kullanmıyorum"]),
        q("mevcut_yontem", "İlaçlarınızı şu an nasıl takip ediyorsunuz?", "checkbox",
          "yasli", choices=["Hafızamla", "Kâğıda yazarak", "Haftalık ilaç kutusu",
                            "Telefon alarmı", "Bir yakınım hatırlatıyor", "Diğer"]),
        *PROBLEMS_ELDERLY,
        q("on_memnuniyet", "Şu an ilaçlarınızı takip etme şeklinizden ne kadar "
          "memnunsunuz?", "scale", "yasli", SATISFIED),
    ],
    "family": [
        q("yakinlik", "Yaşlı yakınınızla yakınlığınız", "choice", "aile",
          choices=["Çocuğu", "Torunu", "Eşi", "Bakım veren", "Diğer"]),
        q("ayni_ev", "Yakınınızla aynı evde mi yaşıyorsunuz?", "choice", "aile",
          choices=["Evet", "Hayır"]),
        *PROBLEMS_FAMILY,
        q("on_memnuniyet_aile", "Şu an yakınınızın ilaç takibinden ne kadar "
          "memnunsunuz?", "scale", "aile", SATISFIED),
    ],
    "tail": [],
}

POST = {
    "title": "Akıllı İlaç Takip — Son Anket (Kullanım Sonrası)",
    "description": "Uygulamayı denedikten SONRA doldurulur. Yaklaşık 5 dakika sürer.",
    "elderly": [
        # --- Kamera taraması ve sesli okuma (Yakup + Joud)
        q("tarama_kolay", "İlaç kutusunu kameraya taratmak kolaydı.", "scale", "yasli",
          AGREE, owner="Yakup"),
        q("ses_anlasilir", "Uygulamanın sesi açık ve anlaşılırdı.", "scale", "yasli",
          AGREE, owner="Joud"),
        q("ses_hiz_uygun", "Okuma hızı benim için uygundu.", "scale", "yasli",
          AGREE, owner="Joud"),
        q("ses_hiz_tercih", "Okuma hızı hakkında ne düşünüyorsunuz?", "choice", "yasli",
          choices=["Daha yavaş olmalı", "Böyle iyi", "Daha hızlı olmalı"], owner="Joud"),
        q("ilac_adi_dogru", "Uygulama ilacımın adını doğru söyledi.", "scale", "yasli",
          AGREE, owner="Joud"),
        q("skt_dogru", "Uygulama son kullanma tarihini doğru söyledi.", "scale", "yasli",
          AGREE, owner="Joud"),
        q("uyari_anlasilir", "Emin olmadığında söylediği \"Bu ilaç ... olabilir, "
          "kontrol edin\" uyarısı anlaşılırdı.", "scale", "yasli", AGREE, owner="Joud",
          required=False, help_text="Bu uyarıyı hiç duymadıysanız boş bırakın."),
        q("gozluksuz", "Gözlüğüm yanımda olmasa da ilacımı tanıyabildim.", "scale",
          "yasli", AGREE, owner="Joud"),
        # --- Hatırlatma ve arayüz (Hikmet)
        q("hatirlatma_zamaninda", "İlaç saatim geldiğinde hatırlatma zamanında geldi.",
          "scale", "yasli", AGREE, owner="Hikmet"),
        q("yazi_buyuk", "Ekrandaki yazılar ve düğmeler yeterince büyüktü.", "scale",
          "yasli", AGREE, owner="Hikmet"),
        q("onay_kolay", "\"İlacı aldım\" diye onaylamak kolaydı.", "scale", "yasli",
          AGREE, owner="Hikmet"),
        # --- İlaç kartı (Yaman)
        q("ilac_karti", "İlaç kartında ilacımın adı, saati ve fotoğrafı anlaşılırdı.",
          "scale", "yasli", AGREE, owner="Yaman"),
        # --- Pilot süresince sorunlar (ön anketle karşılaştırılır)
        q("_h_yasli", "Uygulamayı kullandığınız günler", "header", "yasli",
          help_text="Aşağıdaki soruları uygulamayı KULLANDIĞINIZ günleri düşünerek "
                    "cevaplayın."),
        *PROBLEMS_ELDERLY,
        q("memnuniyet", "Uygulamadan genel olarak ne kadar memnunsunuz?", "scale",
          "yasli", SATISFIED),
        q("kullanmaya_devam", "Bu uygulamayı kullanmaya devam etmek isterim.", "scale",
          "yasli", AGREE),
    ],
    "family": [
        q("panel_kolay", "Aile ekranından yakınımın ilacı alıp almadığını görmek "
          "kolaydı.", "scale", "aile", AGREE, owner="Yaman"),
        q("ilac_ekleme_kolay", "Yeni ilaç eklemek ve saat ayarlamak kolaydı.", "scale",
          "aile", EASY, owner="Yaman"),
        q("aile_guven", "Uygulama sayesinde yakınımın ilaçları konusunda daha az "
          "endişeleniyorum.", "scale", "aile", AGREE, owner="genel"),
        q("_h_aile", "Uygulamayı kullandığınız günler", "header", "aile",
          help_text="Aşağıdaki soruları uygulamanın KULLANILDIĞI günleri düşünerek "
                    "cevaplayın."),
        *PROBLEMS_FAMILY,
        q("memnuniyet_aile", "Bir aile üyesi olarak uygulamadan genel olarak ne kadar "
          "memnunsunuz?", "scale", "aile", SATISFIED),
        q("tavsiye", "Bu uygulamayı benzer durumdaki ailelere tavsiye ederim.", "scale",
          "aile", AGREE),
    ],
    "tail": [
        q("begenilen", "En çok neyi beğendiniz?", "paragraph", required=False),
        q("zorlanilan", "Nerede zorlandınız?", "paragraph", required=False),
        q("oneri", "Önerileriniz", "paragraph", required=False),
    ],
}

# Analizde "memnuniyet hedefi" (≥ 4) için kullanılan sorular
SATISFACTION_KEYS = {"memnuniyet": ROLE_ELDERLY, "memnuniyet_aile": ROLE_FAMILY}


def all_questions(form: dict) -> list[dict]:
    return COMMON_HEAD + form["elderly"] + form["family"] + form["tail"]
