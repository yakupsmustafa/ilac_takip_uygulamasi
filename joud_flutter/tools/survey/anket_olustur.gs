/**
 * Akıllı İlaç Takip — Kullanıcı denemesi anketleri (Joud)
 *
 * OTOMATİK ÜRETİLDİ — elle düzenlemeyin.
 * Kaynak: tools/survey/questions.py  →  python tools/survey/build_form_script.py
 *
 * Kullanım: script.google.com > Yeni proje > bu içeriği yapıştır >
 *           "anketleriOlustur" seç > ▶ Çalıştır > Yürütme günlüğündeki bağlantılar.
 * Her çalıştırma YENİ iki form oluşturur (eskiler silinmez).
 */

const ONAM_METNI = "Bu anket, Selçuk Üniversitesi Teknoloji Fakültesi Bilgisayar Mühendisliği Bölümü \"Topluma Hizmet Uygulamaları\" dersi kapsamında geliştirilen \"Yaşlılar İçin Sesli ve Görsel Akıllı İlaç Takip Sistemi\" projesi için yapılmaktadır (Danışman: Prof. Dr. Nurettin Doğan).\n\n• Katılım tamamen gönüllüdür; istediğiniz an bırakabilirsiniz.\n• Adınız, telefonunuz veya adresiniz SORULMAZ. Size verilen katılımcı kodu (örn. K01) ile ön ve son anket eşleştirilir.\n• Cevaplar sadece proje ekibi tarafından görülür, sadece bu proje için kullanılır ve proje sonunda silinir.\n• Uygulama tıbbi tavsiye vermez; ilaç ve doz konusunda doktorunuza veya eczacınıza danışınız.\n\nAnketi ekip üyesi soruları sesli okuyarak sizinle birlikte doldurabilir.";
const ONAM_SECENEK = "Bilgilendirme metnini okudum / dinledim ve gönüllü olarak katılmayı kabul ediyorum.";
const ROL_YASLI = "Yaşlı kullanıcı (ilacı kullanan kişi)";
const ROL_AILE = "Aile üyesi / bakım veren";
const ON_ANKET = {
  "title": "Akıllı İlaç Takip — Ön Anket (Kullanım Öncesi)",
  "description": "Uygulamayı denemeden ÖNCE doldurulur. Yaklaşık 3 dakika sürer.",
  "head": [
    {
      "key": "kod",
      "text": "Katılımcı kodu",
      "kind": "text",
      "section": "ortak",
      "labels": null,
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": "Ekip üyesinin size verdiği kod (örn. K01). Ön ve son ankette aynı olmalı."
    },
    {
      "key": "rol",
      "text": "Ankete hangi rolle katılıyorsunuz?",
      "kind": "choice",
      "section": "ortak",
      "labels": null,
      "choices": [
        "Yaşlı kullanıcı (ilacı kullanan kişi)",
        "Aile üyesi / bakım veren"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "elderly": [
    {
      "key": "yas",
      "text": "Yaş aralığınız",
      "kind": "choice",
      "section": "yasli",
      "labels": null,
      "choices": [
        "60-64",
        "65-69",
        "70-74",
        "75-79",
        "80 ve üzeri"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "ilac_sayisi",
      "text": "Her gün kaç farklı ilaç kullanıyorsunuz?",
      "kind": "choice",
      "section": "yasli",
      "labels": null,
      "choices": [
        "1",
        "2-3",
        "4-5",
        "6 ve üzeri"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "gozluk",
      "text": "Okumak için gözlük kullanıyor musunuz?",
      "kind": "choice",
      "section": "yasli",
      "labels": null,
      "choices": [
        "Evet, her zaman",
        "Bazen",
        "Hayır"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "telefon",
      "text": "Akıllı telefonu ne sıklıkla kullanıyorsunuz?",
      "kind": "choice",
      "section": "yasli",
      "labels": null,
      "choices": [
        "Her gün",
        "Haftada birkaç kez",
        "Nadiren",
        "Hiç kullanmıyorum"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "mevcut_yontem",
      "text": "İlaçlarınızı şu an nasıl takip ediyorsunuz?",
      "kind": "checkbox",
      "section": "yasli",
      "labels": null,
      "choices": [
        "Hafızamla",
        "Kâğıda yazarak",
        "Haftalık ilaç kutusu",
        "Telefon alarmı",
        "Bir yakınım hatırlatıyor",
        "Diğer"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_unutma",
      "text": "İlacımı almayı ne sıklıkla unuturum?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_karistirma",
      "text": "İlaçlarımın adını veya saatini ne sıklıkla karıştırırım?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_okuyamama",
      "text": "İlaç kutusundaki küçük yazıları ne sıklıkla okuyamam?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_skt",
      "text": "İlacın son kullanma tarihini ne sıklıkla kontrol edemem?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "on_memnuniyet",
      "text": "Şu an ilaçlarınızı takip etme şeklinizden ne kadar memnunsunuz?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiç memnun değilim",
        "Çok memnunum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "family": [
    {
      "key": "yakinlik",
      "text": "Yaşlı yakınınızla yakınlığınız",
      "kind": "choice",
      "section": "aile",
      "labels": null,
      "choices": [
        "Çocuğu",
        "Torunu",
        "Eşi",
        "Bakım veren",
        "Diğer"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "ayni_ev",
      "text": "Yakınınızla aynı evde mi yaşıyorsunuz?",
      "kind": "choice",
      "section": "aile",
      "labels": null,
      "choices": [
        "Evet",
        "Hayır"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "aile_endise",
      "text": "Yakınımın ilaçlarını düzenli alıp almadığından ne sıklıkla endişe ederim?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "aile_takip_zor",
      "text": "Yakınımın ilaç kullanımını uzaktan takip etmekte ne sıklıkla zorlanırım?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "on_memnuniyet_aile",
      "text": "Şu an yakınınızın ilaç takibinden ne kadar memnunsunuz?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiç memnun değilim",
        "Çok memnunum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "tail": []
};
const SON_ANKET = {
  "title": "Akıllı İlaç Takip — Son Anket (Kullanım Sonrası)",
  "description": "Uygulamayı denedikten SONRA doldurulur. Yaklaşık 5 dakika sürer.",
  "head": [
    {
      "key": "kod",
      "text": "Katılımcı kodu",
      "kind": "text",
      "section": "ortak",
      "labels": null,
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": "Ekip üyesinin size verdiği kod (örn. K01). Ön ve son ankette aynı olmalı."
    },
    {
      "key": "rol",
      "text": "Ankete hangi rolle katılıyorsunuz?",
      "kind": "choice",
      "section": "ortak",
      "labels": null,
      "choices": [
        "Yaşlı kullanıcı (ilacı kullanan kişi)",
        "Aile üyesi / bakım veren"
      ],
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "elderly": [
    {
      "key": "tarama_kolay",
      "text": "İlaç kutusunu kameraya taratmak kolaydı.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Yakup",
      "help": ""
    },
    {
      "key": "ses_anlasilir",
      "text": "Uygulamanın sesi açık ve anlaşılırdı.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "ses_hiz_uygun",
      "text": "Okuma hızı benim için uygundu.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "ses_hiz_tercih",
      "text": "Okuma hızı hakkında ne düşünüyorsunuz?",
      "kind": "choice",
      "section": "yasli",
      "labels": null,
      "choices": [
        "Daha yavaş olmalı",
        "Böyle iyi",
        "Daha hızlı olmalı"
      ],
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "ilac_adi_dogru",
      "text": "Uygulama ilacımın adını doğru söyledi.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "skt_dogru",
      "text": "Uygulama son kullanma tarihini doğru söyledi.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "uyari_anlasilir",
      "text": "Emin olmadığında söylediği \"Bu ilaç ... olabilir, kontrol edin\" uyarısı anlaşılırdı.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": false,
      "owner": "Joud",
      "help": "Bu uyarıyı hiç duymadıysanız boş bırakın."
    },
    {
      "key": "gozluksuz",
      "text": "Gözlüğüm yanımda olmasa da ilacımı tanıyabildim.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Joud",
      "help": ""
    },
    {
      "key": "hatirlatma_zamaninda",
      "text": "İlaç saatim geldiğinde hatırlatma zamanında geldi.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Hikmet",
      "help": ""
    },
    {
      "key": "yazi_buyuk",
      "text": "Ekrandaki yazılar ve düğmeler yeterince büyüktü.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Hikmet",
      "help": ""
    },
    {
      "key": "onay_kolay",
      "text": "\"İlacı aldım\" diye onaylamak kolaydı.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Hikmet",
      "help": ""
    },
    {
      "key": "ilac_karti",
      "text": "İlaç kartında ilacımın adı, saati ve fotoğrafı anlaşılırdı.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Yaman",
      "help": ""
    },
    {
      "key": "_h_yasli",
      "text": "Uygulamayı kullandığınız günler",
      "kind": "header",
      "section": "yasli",
      "labels": null,
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": "Aşağıdaki soruları uygulamayı KULLANDIĞINIZ günleri düşünerek cevaplayın."
    },
    {
      "key": "sorun_unutma",
      "text": "İlacımı almayı ne sıklıkla unuturum?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_karistirma",
      "text": "İlaçlarımın adını veya saatini ne sıklıkla karıştırırım?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_okuyamama",
      "text": "İlaç kutusundaki küçük yazıları ne sıklıkla okuyamam?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "sorun_skt",
      "text": "İlacın son kullanma tarihini ne sıklıkla kontrol edemem?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "memnuniyet",
      "text": "Uygulamadan genel olarak ne kadar memnunsunuz?",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Hiç memnun değilim",
        "Çok memnunum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "kullanmaya_devam",
      "text": "Bu uygulamayı kullanmaya devam etmek isterim.",
      "kind": "scale",
      "section": "yasli",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "family": [
    {
      "key": "panel_kolay",
      "text": "Aile ekranından yakınımın ilacı alıp almadığını görmek kolaydı.",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "Yaman",
      "help": ""
    },
    {
      "key": "ilac_ekleme_kolay",
      "text": "Yeni ilaç eklemek ve saat ayarlamak kolaydı.",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Çok zor",
        "Çok kolay"
      ],
      "choices": null,
      "required": true,
      "owner": "Yaman",
      "help": ""
    },
    {
      "key": "aile_guven",
      "text": "Uygulama sayesinde yakınımın ilaçları konusunda daha az endişeleniyorum.",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "_h_aile",
      "text": "Uygulamayı kullandığınız günler",
      "kind": "header",
      "section": "aile",
      "labels": null,
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": "Aşağıdaki soruları uygulamanın KULLANILDIĞI günleri düşünerek cevaplayın."
    },
    {
      "key": "aile_endise",
      "text": "Yakınımın ilaçlarını düzenli alıp almadığından ne sıklıkla endişe ederim?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "aile_takip_zor",
      "text": "Yakınımın ilaç kullanımını uzaktan takip etmekte ne sıklıkla zorlanırım?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiçbir zaman",
        "Her zaman"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "memnuniyet_aile",
      "text": "Bir aile üyesi olarak uygulamadan genel olarak ne kadar memnunsunuz?",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Hiç memnun değilim",
        "Çok memnunum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "tavsiye",
      "text": "Bu uygulamayı benzer durumdaki ailelere tavsiye ederim.",
      "kind": "scale",
      "section": "aile",
      "labels": [
        "Kesinlikle katılmıyorum",
        "Kesinlikle katılıyorum"
      ],
      "choices": null,
      "required": true,
      "owner": "genel",
      "help": ""
    }
  ],
  "tail": [
    {
      "key": "begenilen",
      "text": "En çok neyi beğendiniz?",
      "kind": "paragraph",
      "section": "ortak",
      "labels": null,
      "choices": null,
      "required": false,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "zorlanilan",
      "text": "Nerede zorlandınız?",
      "kind": "paragraph",
      "section": "ortak",
      "labels": null,
      "choices": null,
      "required": false,
      "owner": "genel",
      "help": ""
    },
    {
      "key": "oneri",
      "text": "Önerileriniz",
      "kind": "paragraph",
      "section": "ortak",
      "labels": null,
      "choices": null,
      "required": false,
      "owner": "genel",
      "help": ""
    }
  ]
};

function anketleriOlustur() {
  [ON_ANKET, SON_ANKET].forEach(function (def) {
    const s = formOlustur_(def);
    Logger.log('\n=== ' + s.baslik +
      '\nKatılımcı bağlantısı : ' + s.katilimci +
      '\nDüzenleme bağlantısı : ' + s.duzenle +
      '\nYanıt tablosu        : ' + s.tablo);
  });
}

function formOlustur_(def) {
  const form = FormApp.create(def.title);
  form.setDescription(def.description + '\n\n' + ONAM_METNI);
  form.setProgressBar(true);
  form.setShowLinkToRespondAgain(true);   // aynı cihazda sıradaki katılımcı için
  form.setConfirmationMessage('Teşekkür ederiz! Cevaplarınız kaydedildi.');

  form.addCheckboxItem()
    .setTitle('Onam')
    .setChoiceValues([ONAM_SECENEK])
    .setRequired(true);

  let rolSorusu = null;
  def.head.forEach(function (q) {
    const it = soruEkle_(form, q);
    if (q.key === 'rol') rolSorusu = it;
  });

  const sayfaYasli = form.addPageBreakItem().setTitle(ROL_YASLI);
  def.elderly.forEach(function (q) { soruEkle_(form, q); });

  const sayfaAile = form.addPageBreakItem().setTitle(ROL_AILE);
  def.family.forEach(function (q) { soruEkle_(form, q); });

  if (def.tail.length) {
    const sayfaSon = form.addPageBreakItem().setTitle('Son sorular');
    def.tail.forEach(function (q) { soruEkle_(form, q); });
    // Yaşlı bölümü bitince aile bölümünü atla, son sorulara geç.
    sayfaAile.setGoToPage(sayfaSon);
  } else {
    // Yaşlı bölümü bitince anketi gönder.
    sayfaAile.setGoToPage(FormApp.PageNavigationType.SUBMIT);
  }

  // Role göre ilgili bölüme yönlendirme
  rolSorusu.setChoices([
    rolSorusu.createChoice(ROL_YASLI, sayfaYasli),
    rolSorusu.createChoice(ROL_AILE, sayfaAile),
  ]);

  const tablo = SpreadsheetApp.create(def.title + ' (Yanıtlar)');
  form.setDestination(FormApp.DestinationType.SPREADSHEET, tablo.getId());

  return {
    baslik: def.title,
    katilimci: form.getPublishedUrl(),
    duzenle: form.getEditUrl(),
    tablo: tablo.getUrl(),
  };
}

function soruEkle_(form, q) {
  if (q.kind === 'header') {
    return form.addSectionHeaderItem().setTitle(q.text).setHelpText(q.help || '');
  }
  let it;
  switch (q.kind) {
    case 'scale':
      it = form.addScaleItem().setBounds(1, 5).setLabels(q.labels[0], q.labels[1]);
      break;
    case 'choice':
      it = form.addMultipleChoiceItem();
      if (q.key !== 'rol') it.setChoiceValues(q.choices);
      break;
    case 'checkbox':
      it = form.addCheckboxItem().setChoiceValues(q.choices);
      break;
    case 'text':
      it = form.addTextItem();
      break;
    case 'paragraph':
      it = form.addParagraphTextItem();
      break;
    default:
      throw new Error('Bilinmeyen soru türü: ' + q.kind);
  }
  it.setTitle(q.text).setRequired(q.required);
  if (q.help) it.setHelpText(q.help);
  return it;
}
