"""questions.py'den Google Apps Script üretir (anket_olustur.gs).

Kullanım:
    python tools/survey/build_form_script.py

Sonra:
  1. https://script.google.com  →  "Yeni proje"
  2. Kod.gs içeriğini silip anket_olustur.gs içeriğini yapıştırın, kaydedin.
  3. Üstten "anketleriOlustur" fonksiyonunu seçip ▶ Çalıştır.
     (İlk seferde Google izin ister: "Gelişmiş > ... projesine git > İzin ver")
  4. "Yürütme günlüğü"nde iki anketin ve yanıt tablolarının bağlantıları çıkar.
"""

import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import questions as Q  # noqa: E402

OUT = HERE / "anket_olustur.gs"


def form_def(form: dict) -> dict:
    return {
        "title": form["title"],
        "description": form["description"],
        "head": Q.COMMON_HEAD,
        "elderly": form["elderly"],
        "family": form["family"],
        "tail": form["tail"],
    }


JS = r"""/**
 * Akıllı İlaç Takip — Kullanıcı denemesi anketleri (Joud)
 *
 * OTOMATİK ÜRETİLDİ — elle düzenlemeyin.
 * Kaynak: tools/survey/questions.py  →  python tools/survey/build_form_script.py
 *
 * Kullanım: script.google.com > Yeni proje > bu içeriği yapıştır >
 *           "anketleriOlustur" seç > ▶ Çalıştır > Yürütme günlüğündeki bağlantılar.
 * Her çalıştırma YENİ iki form oluşturur (eskiler silinmez).
 */

const ONAM_METNI = __CONSENT_TEXT__;
const ONAM_SECENEK = __CONSENT_CHOICE__;
const ROL_YASLI = __ROLE_ELDERLY__;
const ROL_AILE = __ROLE_FAMILY__;
const ON_ANKET = __PRE__;
const SON_ANKET = __POST__;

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
"""


def check_unique_titles(form: dict) -> None:
    """Google Forms CSV'sinde sütun adı = soru metni; aynı metin iki kez olmamalı."""
    titles = [x["text"] for x in Q.all_questions(form) if x["kind"] != "header"]
    dup = {t for t in titles if titles.count(t) > 1}
    if dup:
        sys.exit(f"HATA: '{form['title']}' içinde tekrarlanan soru metni: {dup}")


def main() -> None:
    for f in (Q.PRE, Q.POST):
        check_unique_titles(f)

    def js(v):
        return json.dumps(v, ensure_ascii=False, indent=2)

    out = (JS
           .replace("__CONSENT_TEXT__", js(Q.CONSENT_TEXT))
           .replace("__CONSENT_CHOICE__", js(Q.CONSENT_CHOICE))
           .replace("__ROLE_ELDERLY__", js(Q.ROLE_ELDERLY))
           .replace("__ROLE_FAMILY__", js(Q.ROLE_FAMILY))
           .replace("__PRE__", js(form_def(Q.PRE)))
           .replace("__POST__", js(form_def(Q.POST))))
    OUT.write_text(out, encoding="utf-8")

    n_pre = sum(x["kind"] != "header" for x in Q.all_questions(Q.PRE))
    n_post = sum(x["kind"] != "header" for x in Q.all_questions(Q.POST))
    print(f"Yazıldı: {OUT}")
    print(f"Ön anket: {n_pre} soru, son anket: {n_post} soru (+ onam)")


if __name__ == "__main__":
    main()
