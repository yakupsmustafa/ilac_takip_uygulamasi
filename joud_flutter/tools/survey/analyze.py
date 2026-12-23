"""Kullanıcı denemesi anket analizi (Joud).

Google Forms yanıt tablosunu CSV olarak indirin:
  Yanıt tablosu (Google E-Tablolar) > Dosya > İndir > Virgülle ayrılmış değerler (.csv)

Kullanım:
    python tools/survey/analyze.py --on on_anket.csv --son son_anket.csv
    python tools/survey/analyze.py --son son_anket.csv          # sadece son anket

Çıktı: konsola ve tools/survey/anket_raporu.md dosyasına Türkçe rapor.

Hedef (proje teklif formu): kullanıcı ve aile memnuniyeti 5'li ölçekte
ortalama ≥ 4.
"""

import argparse
import csv
import sys
from collections import Counter
from datetime import datetime
from pathlib import Path
from statistics import mean

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import questions as Q  # noqa: E402

TARGET = 4.0
OUT = HERE / "anket_raporu.md"


def read_csv(path: Path) -> list[dict]:
    with path.open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def by_key(rows: list[dict], form: dict) -> list[dict]:
    """CSV satırlarını {soru_key: cevap} biçimine çevirir (sütun adı = soru metni)."""
    qs = [x for x in Q.all_questions(form) if x["kind"] != "header"]
    if rows:
        missing = [x["text"] for x in qs if x["text"] not in rows[0]]
        if missing:
            print(f"  UYARI: '{form['title']}' CSV'sinde bulunamayan sütunlar "
                  f"({len(missing)}): {missing[:3]}...")
    out = []
    for r in rows:
        d = {x["key"]: (r.get(x["text"]) or "").strip() for x in qs}
        d["kod"] = d.get("kod", "").upper().replace(" ", "")
        out.append(d)
    return out


def num(v: str) -> float | None:
    try:
        x = float(v.replace(",", "."))
    except (ValueError, AttributeError):
        return None
    return x if 1 <= x <= 5 else None


def avg(rows: list[dict], key: str) -> tuple[float | None, int, int]:
    """(ortalama, cevap sayısı, 4-5 verenlerin sayısı)"""
    vals = [v for v in (num(r.get(key, "")) for r in rows) if v is not None]
    if not vals:
        return None, 0, 0
    return mean(vals), len(vals), sum(v >= 4 for v in vals)


def fmt(x: float | None) -> str:
    return "-" if x is None else f"{x:.2f}"


def role_rows(rows, role):
    return [r for r in rows if r.get("rol") == role]


def scale_questions(form: dict, section: str) -> list[dict]:
    return [x for x in form[section] if x["kind"] == "scale"]


def report(pre_rows: list[dict] | None, post_rows: list[dict]) -> str:
    L = ["# Kullanıcı Denemesi Anket Raporu", "",
         f"Tarih: {datetime.now():%d.%m.%Y %H:%M}  ",
         f"Proje: {Q.PROJECT}", ""]

    post_e = role_rows(post_rows, Q.ROLE_ELDERLY)
    post_f = role_rows(post_rows, Q.ROLE_FAMILY)
    L += ["## Katılımcılar", "",
          "| | Yaşlı kullanıcı | Aile üyesi | Toplam |", "|---|---|---|---|"]
    if pre_rows is not None:
        pre_e = role_rows(pre_rows, Q.ROLE_ELDERLY)
        pre_f = role_rows(pre_rows, Q.ROLE_FAMILY)
        L.append(f"| Ön anket | {len(pre_e)} | {len(pre_f)} | {len(pre_rows)} |")
    L.append(f"| Son anket | {len(post_e)} | {len(post_f)} | {len(post_rows)} |")
    if pre_rows is not None:
        pre_codes = {r["kod"] for r in pre_rows if r["kod"]}
        post_codes = {r["kod"] for r in post_rows if r["kod"]}
        L.append(f"| Ön + son eşleşen (aynı kod) | | | {len(pre_codes & post_codes)} |")
    L.append("")

    # --- Memnuniyet hedefi
    L += ["## Memnuniyet hedefi (5'li ölçekte ortalama ≥ 4)", "",
          "| Grup | Ortalama | Cevap | 4-5 veren | Sonuç |", "|---|---|---|---|---|"]
    all_vals = []
    for key, role in Q.SATISFACTION_KEYS.items():
        rows = role_rows(post_rows, role)
        m, n, hi = avg(rows, key)
        all_vals += [v for v in (num(r.get(key, "")) for r in rows) if v is not None]
        ok = "" if m is None else ("✅" if m >= TARGET else "❌")
        L.append(f"| {role} | {fmt(m)} | {n} | {hi} | {ok} |")
    if all_vals:
        m = mean(all_vals)
        L.append(f"| **Tümü** | **{m:.2f}** | {len(all_vals)} | "
                 f"{sum(v >= 4 for v in all_vals)} | {'✅ HEDEF TUTTU' if m >= TARGET else '❌ hedefin altında'} |")
    L.append("")

    # --- Ön / son karşılaştırma (aynı katılımcı kodu)
    if pre_rows is not None:
        L += ["## Ön anket – son anket karşılaştırması", "",
              "Aynı katılımcı kodunun ön ve son cevapları eşleştirildi. Sorun sıklığında "
              "(1 = hiçbir zaman, 5 = her zaman) **düşüş iyileşme** demektir.", "",
              "| Soru | Eşleşen | Ön ort. | Son ort. | Değişim |", "|---|---|---|---|---|"]
        pre_by_code = {r["kod"]: r for r in pre_rows if r["kod"]}
        pairs_keys = [(x["key"], x["key"], x["text"], True)
                      for x in Q.PROBLEMS_ELDERLY + Q.PROBLEMS_FAMILY]
        pairs_keys += [("on_memnuniyet", "memnuniyet", "Memnuniyet (yaşlı)", False),
                       ("on_memnuniyet_aile", "memnuniyet_aile", "Memnuniyet (aile)", False)]
        for pre_key, post_key, text, lower_better in pairs_keys:
            pre_v, post_v = [], []
            for r in post_rows:
                p = pre_by_code.get(r["kod"])
                a = num(p.get(pre_key, "")) if p else None
                b = num(r.get(post_key, ""))
                if a is not None and b is not None:
                    pre_v.append(a)
                    post_v.append(b)
            if not pre_v:
                L.append(f"| {text} | 0 | - | - | - |")
                continue
            d = mean(post_v) - mean(pre_v)
            good = (d < 0) if lower_better else (d > 0)
            arrow = "✅ iyileşti" if good and abs(d) >= 0.01 else ("➖" if abs(d) < 0.01 else "⚠️ kötüleşti")
            L.append(f"| {text} | {len(pre_v)} | {mean(pre_v):.2f} | {mean(post_v):.2f} | "
                     f"{d:+.2f} {arrow} |")
        L.append("")

    # --- Özellik bazında (ekip üyelerine göre)
    L += ["## Son anket: özellik bazında puanlar", "",
          "| Bölüm | Soru | Ortalama | Cevap | 4-5 veren |", "|---|---|---|---|---|"]
    problem_keys = {x["key"] for x in Q.PROBLEMS_ELDERLY + Q.PROBLEMS_FAMILY}
    for section, rows in (("elderly", post_e), ("family", post_f)):
        for x in scale_questions(Q.POST, section):
            if x["key"] in problem_keys:
                continue  # karşılaştırma tablosunda var
            m, n, hi = avg(rows, x["key"])
            L.append(f"| {x['owner']} | {x['text']} | {fmt(m)} | {n} | "
                     f"{hi} ({100 * hi / n:.0f}%) |" if n else
                     f"| {x['owner']} | {x['text']} | - | 0 | - |")
    L.append("")

    # --- Okuma hızı tercihi (Joud)
    speed = Counter(r.get("ses_hiz_tercih", "") for r in post_e if r.get("ses_hiz_tercih"))
    if speed:
        L += ["## Okuma hızı tercihi (sesli okuma ayarı için)", "",
              "| Cevap | Kişi |", "|---|---|"]
        for choice in next(x for x in Q.POST["elderly"] if x["key"] == "ses_hiz_tercih")["choices"]:
            L.append(f"| {choice} | {speed.get(choice, 0)} |")
        L.append("")

    # --- Açık uçlu
    for x in Q.POST["tail"]:
        answers = [r[x["key"]] for r in post_rows if r.get(x["key"])]
        if answers:
            L += [f"## {x['text']}", ""] + [f"- {a}" for a in answers] + [""]

    return "\n".join(L) + "\n"


def main() -> None:
    ap = argparse.ArgumentParser(description="Kullanıcı denemesi anket analizi.")
    ap.add_argument("--on", type=Path, help="Ön anket CSV")
    ap.add_argument("--son", type=Path, required=True, help="Son anket CSV")
    ap.add_argument("--cikti", type=Path, default=OUT)
    args = ap.parse_args()

    pre = by_key(read_csv(args.on), Q.PRE) if args.on else None
    post = by_key(read_csv(args.son), Q.POST)
    text = report(pre, post)
    args.cikti.write_text(text, encoding="utf-8")
    print(text)
    print(f"Rapor: {args.cikti}")


if __name__ == "__main__":
    main()
