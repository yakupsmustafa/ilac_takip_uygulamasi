"""İlaç adı ve son kullanma tarihi okuma doğruluğu testi (Joud).

Proje teklif formundaki hedef: "İlaç adı ve son kullanma tarihinin doğru
sesli okunma oranı ≥ %90 (farklı ilaç kutularından oluşan test seti)".

Kullanım:
    # Gerçek test seti (fotoğraflar + OCR çıktısı):
    python tools/eval_accuracy.py tools/testset/labels.csv

    # Sentetik veri (gerçek fotoğraflar hazır olana kadar):
    python tools/eval_accuracy.py --sentetik 300 --gurultu orta
    python tools/eval_accuracy.py --sentetik 300 --gurultu orta --tek-satir

Adımlar:
  1. labels.csv okunur, doğru cevaplar TİTCK veritabanından bulunur.
  2. Eşleştirme, uygulamadaki Dart kodunun AYNISIYLA yapılır
     (test/eval/predict_test.dart, `flutter test` ile çalıştırılır).
  3. Sonuçlar karşılaştırılır; konsola ve tools/testset/ altına
     Türkçe rapor (rapor_*.md) ve hata listesi (hatalar_*.csv) yazılır.
"""

import argparse
import csv
import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(HERE))
from turkish_text import extract_brand, normalize  # noqa: E402

DB = ROOT / "assets" / "db" / "drugs.db"
TESTSET = HERE / "testset"
WORK = TESTSET / ".work"
PREDICT_TEST = "test/eval/predict_test.dart"
KPI_TARGET = 0.90

COLUMNS = ["photo", "true_barcode", "true_name", "true_expiry",
           "ocr_text", "ocr_barcode", "ocr_expiry", "note"]


# ---------------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------------

def parse_month_year(s: str) -> tuple[int, int] | None:
    """SKT'yi (yıl, ay) olarak okur.

    Desteklenen biçimler: "03/2028", "3.2028", "2028-03" (Yakup'un çıktısı),
    "31.03.2028", "2028-03-31", "280331" (karekod (17) alanı, YYAAGG).
    """
    s = (s or "").strip()
    if not s:
        return None
    nums = re.findall(r"\d+", s)
    try:
        if len(nums) == 1 and len(nums[0]) == 6:          # YYAAGG
            y, m = 2000 + int(nums[0][:2]), int(nums[0][2:4])
        elif len(nums) == 2:
            a, b = nums
            y, m = (int(a), int(b)) if len(a) == 4 else (int(b), int(a))
        elif len(nums) == 3:
            y, m = ((int(nums[0]), int(nums[1])) if len(nums[0]) == 4
                    else (int(nums[2]), int(nums[1])))
        else:
            return None
    except ValueError:
        return None
    if y < 100:
        y += 2000
    return (y, m) if 1 <= m <= 12 else None


def find_flutter() -> str:
    for name in ("flutter", "flutter.bat"):
        p = shutil.which(name)
        if p:
            return p
    fallback = Path(r"C:\src\flutter\bin\flutter.bat")
    if fallback.exists():
        return str(fallback)
    sys.exit("HATA: 'flutter' bulunamadı. Flutter'ın PATH'te olduğundan emin olun.")


def load_db():
    con = sqlite3.connect(DB)
    by_barcode = {bc: (bn, name) for bc, bn, name in con.execute(
        "SELECT barcode, brand_norm, name FROM drugs WHERE barcode != ''")}
    brand_names = {}
    for bn, brand in con.execute("SELECT brand_norm, brand FROM drugs ORDER BY id"):
        brand_names.setdefault(bn, brand)
    con.close()
    return by_barcode, brand_names


# ---------------------------------------------------------------------------
# 1) Hazırlık
# ---------------------------------------------------------------------------

def read_labels(path: Path) -> list[dict]:
    with path.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    missing = [c for c in ("photo", "ocr_text") if rows and c not in rows[0]]
    if missing:
        sys.exit(f"HATA: {path.name} içinde eksik sütunlar: {missing}")
    return rows


def prepare(rows: list[dict], by_barcode, brand_names) -> list[dict]:
    cases = []
    for i, r in enumerate(rows):
        photo = (r.get("photo") or f"satir_{i + 2}").strip()
        ocr_text = (r.get("ocr_text") or "").replace("\\n", "\n")
        ocr_barcode = (r.get("ocr_barcode") or "").strip()
        if not ocr_text.strip() and not ocr_barcode:
            print(f"  UYARI: {photo}: OCR metni ve barkod boş, atlanıyor.")
            continue

        true_bc = (r.get("true_barcode") or "").strip()
        true_name = (r.get("true_name") or "").strip()
        if true_bc and true_bc in by_barcode:
            true_brand = by_barcode[true_bc][0]
        elif true_name:
            true_brand = normalize(extract_brand(true_name) or true_name)
        else:
            print(f"  UYARI: {photo}: doğru ilaç (true_barcode / true_name) yok, atlanıyor.")
            continue
        if true_brand not in brand_names:
            print(f"  UYARI: {photo}: '{true_name or true_bc}' TİTCK listesinde yok "
                  f"(marka: '{true_brand}'). Yine de değerlendiriliyor.")

        cases.append({
            "id": i,
            "photo": photo,
            "true_brand": true_brand,
            "true_ym": parse_month_year(r.get("true_expiry", "")),
            "ocr_ym": parse_month_year(r.get("ocr_expiry", "")),
            "ocr_text": ocr_text,
            "ocr_barcode": ocr_barcode,
            "note": r.get("note", ""),
        })
    return cases


# ---------------------------------------------------------------------------
# 2) Tahmin (Dart)
# ---------------------------------------------------------------------------

def predict(cases: list[dict]) -> tuple[dict, dict]:
    WORK.mkdir(parents=True, exist_ok=True)
    cases_path = WORK / "cases.jsonl"
    out_path = WORK / "predictions.jsonl"
    with cases_path.open("w", encoding="utf-8") as f:
        for c in cases:
            f.write(json.dumps({"id": c["id"], "ocr_text": c["ocr_text"],
                                "ocr_barcode": c["ocr_barcode"]}, ensure_ascii=False) + "\n")
    if out_path.exists():
        out_path.unlink()

    print("Eşleştirme uygulamanın Dart koduyla çalıştırılıyor (flutter test)...")
    env = dict(os.environ, EVAL_CASES=str(cases_path), EVAL_OUT=str(out_path))
    proc = subprocess.run([find_flutter(), "test", PREDICT_TEST, "--reporter", "compact"],
                          cwd=ROOT, env=env, capture_output=True, text=True,
                          encoding="utf-8", errors="replace")
    if proc.returncode != 0 or not out_path.exists():
        print(proc.stdout[-3000:], proc.stderr[-3000:])
        sys.exit("HATA: Dart tahmin adımı başarısız oldu.")

    meta, preds = {}, {}
    with out_path.open(encoding="utf-8") as f:
        for line in f:
            d = json.loads(line)
            if "_meta" in d:
                meta = d["_meta"]
            else:
                preds[d["id"]] = d
    return meta, preds


# ---------------------------------------------------------------------------
# 3) Değerlendirme
# ---------------------------------------------------------------------------

def final_candidates(pred: dict, by_barcode) -> list[dict]:
    """DrugMatchService.matchDrug ile aynı mantık: barkod önce, sonra metin."""
    out, used = [], set()
    bc = pred.get("barcode")
    if bc and bc in by_barcode:
        bn = by_barcode[bc][0]
        out.append({"brand_norm": bn, "score": 1.0, "source": "barkod", "matched": bc})
        used.add(bn)
    for c in pred["candidates"]:
        if len(out) >= 3:
            break
        if c["brand_norm"] in used:
            continue
        used.add(c["brand_norm"])
        out.append({**c, "source": "metin"})
    return out


def evaluate(cases, preds, by_barcode, threshold: float) -> tuple[dict, list[dict]]:
    rows = []
    for c in cases:
        cands = final_candidates(preds[c["id"]], by_barcode)
        top = cands[0] if cands else None
        name_ok = bool(top and top["brand_norm"] == c["true_brand"])
        rows.append({
            **c,
            "cands": cands,
            "top": top,
            "score": top["score"] if top else 0.0,
            "name_ok": name_ok,
            "top3_ok": any(x["brand_norm"] == c["true_brand"] for x in cands),
            "confident": bool(top and top["score"] >= threshold),
            "exp_ok": (c["ocr_ym"] == c["true_ym"]) if c["true_ym"] else None,
            "ms": preds[c["id"]]["elapsed_us"] / 1000,
        })

    n = len(rows)
    with_exp = [r for r in rows if r["exp_ok"] is not None]
    times = sorted(r["ms"] for r in rows)
    m = {
        "n": n,
        "name_top1": sum(r["name_ok"] for r in rows),
        "name_top3": sum(r["top3_ok"] for r in rows),
        "conf_ok": sum(r["confident"] and r["name_ok"] for r in rows),
        "conf_wrong": sum(r["confident"] and not r["name_ok"] for r in rows),
        "asked": sum(bool(r["top"]) and not r["confident"] for r in rows),
        "asked_ok": sum(bool(r["top"]) and not r["confident"] and r["name_ok"] for r in rows),
        "none": sum(r["top"] is None for r in rows),
        "barcode": sum(bool(r["top"]) and r["top"]["source"] == "barkod" for r in rows),
        "n_exp": len(with_exp),
        "exp_ok": sum(r["exp_ok"] for r in with_exp),
        "both_ok": sum(r["exp_ok"] and r["name_ok"] for r in with_exp),
        "ms_mean": sum(times) / n if n else 0,
        "ms_p95": times[int(0.95 * (n - 1))] if n else 0,
    }
    return m, rows


def threshold_table(rows) -> list[tuple]:
    table = []
    for t in [x / 100 for x in range(60, 101, 5)]:
        auto_ok = sum(r["top"] is not None and r["score"] >= t and r["name_ok"] for r in rows)
        auto_bad = sum(r["top"] is not None and r["score"] >= t and not r["name_ok"] for r in rows)
        asked = sum(r["top"] is not None and r["score"] < t for r in rows)
        table.append((t, auto_ok, auto_bad, asked))
    return table


def pct(a, b) -> str:
    return f"%{100 * a / b:.1f}" if b else "-"


def build_report(title, m, rows, table, threshold, brand_names, synthetic) -> str:
    n = m["n"]
    L = [f"# Doğruluk Testi Raporu — {title}", "",
         f"Tarih: {datetime.now():%d.%m.%Y %H:%M}  ",
         f"Vaka sayısı: **{n}**  ",
         f"Güven eşiği (DrugMatch.confidentScore): **{threshold:.2f}**", ""]
    if synthetic:
        L += ["> ⚠️ **SENTETİK VERİ.** Bu sonuçlar TİTCK listesinden üretilmiş yapay kutu "
              "metinleriyle ölçülmüştür; gerçek fotoğraf doğruluğu DEĞİLDİR. Eşleştirmeyi "
              "geliştirmek ve güven eşiğini ayarlamak için kullanılır.", ""]

    L += ["## İlaç adı", "",
          "| Ölçüt | Sayı | Oran |", "|---|---|---|",
          f"| İlk aday doğru | {m['name_top1']} | {pct(m['name_top1'], n)} |",
          f"| İlk 3 aday içinde | {m['name_top3']} | {pct(m['name_top3'], n)} |",
          f"| Emin + doğru (doğrudan okunur) | {m['conf_ok']} | {pct(m['conf_ok'], n)} |",
          f"| **Emin + YANLIŞ (tehlikeli)** | **{m['conf_wrong']}** | **{pct(m['conf_wrong'], n)}** |",
          f"| Emin değil → kullanıcıya soruldu | {m['asked']} | {pct(m['asked'], n)} |",
          f"| ↳ sorulan ama aday doğruydu | {m['asked_ok']} | {pct(m['asked_ok'], max(m['asked'], 1))} |",
          f"| Hiç aday yok | {m['none']} | {pct(m['none'], n)} |",
          f"| Barkodla bulunan | {m['barcode']} | {pct(m['barcode'], n)} |", ""]

    L += ["## Son kullanma tarihi ve hedef", ""]
    if m["n_exp"]:
        both = m["both_ok"] / m["n_exp"]
        ok = "✅ HEDEF TUTTU" if both >= KPI_TARGET else "❌ hedefin altında"
        L += ["| Ölçüt | Sayı | Oran |", "|---|---|---|",
              f"| SKT doğru (ay/yıl) | {m['exp_ok']}/{m['n_exp']} | {pct(m['exp_ok'], m['n_exp'])} |",
              f"| **İsim + SKT doğru (hedef ≥ %90)** | **{m['both_ok']}/{m['n_exp']}** | "
              f"**{pct(m['both_ok'], m['n_exp'])}** {ok} |", ""]
    else:
        L += ["Bu veri setinde doğru SKT (`true_expiry`) girilmemiş; SKT ve birleşik hedef "
              "ölçülemedi.", ""]

    L += ["## Güven eşiği seçimi", "",
          "Eşik yükseldikçe yanlış ilacı emin şekilde okuma riski azalır ama kullanıcıya "
          "daha sık sorulur.", "",
          "| Eşik | Doğrudan doğru | Doğrudan YANLIŞ | Sorulur |", "|---|---|---|---|"]
    for t, a, b, s in table:
        mark = " ← şu an" if abs(t - threshold) < 1e-9 else ""
        L.append(f"| {t:.2f}{mark} | {pct(a, n)} | {pct(b, n)} | {pct(s, n)} |")

    L += ["", f"Süre (eşleştirme, test ortamı): ortalama {m['ms_mean']:.1f} ms, "
          f"%95'lik {m['ms_p95']:.1f} ms", ""]

    bad = [r for r in rows if not r["name_ok"]]
    if bad:
        L += [f"## Hatalı vakalar (ilk 25 / {len(bad)})", "",
              "| Fotoğraf | Doğru | Tahmin | Puan | Eşleşen metin | Not |", "|---|---|---|---|---|---|"]
        for r in bad[:25]:
            pred = brand_names.get(r["top"]["brand_norm"], r["top"]["brand_norm"]) if r["top"] else "—"
            matched = r["top"]["matched"] if r["top"] else ""
            L.append(f"| {r['photo']} | {brand_names.get(r['true_brand'], r['true_brand'])} | "
                     f"{pred} | {r['score']:.2f} | `{matched}` | {r['note']} |")
    return "\n".join(L) + "\n"


def write_errors_csv(path: Path, rows, brand_names):
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(["photo", "dogru", "tahmin", "puan", "emin", "eslesen", "aday2", "aday3",
                    "skt_dogru", "skt_okunan", "ocr_ilk_80"])
        for r in rows:
            if r["name_ok"] and r["exp_ok"] is not False:
                continue
            names = [brand_names.get(c["brand_norm"], c["brand_norm"]) for c in r["cands"]] + ["", "", ""]
            w.writerow([r["photo"], brand_names.get(r["true_brand"], r["true_brand"]),
                        names[0], f"{r['score']:.3f}", r["confident"],
                        r["top"]["matched"] if r["top"] else "", names[1], names[2],
                        r["true_ym"], r["ocr_ym"], r["ocr_text"][:80].replace("\n", " | ")])


# ---------------------------------------------------------------------------

def main() -> None:
    ap = argparse.ArgumentParser(description="İlaç adı + SKT okuma doğruluğu testi.")
    ap.add_argument("labels", nargs="?", type=Path, help="labels.csv yolu")
    ap.add_argument("--sentetik", type=int, metavar="N",
                    help="Gerçek veri yerine N adet sentetik vaka üret")
    ap.add_argument("--gurultu", choices=["az", "orta", "yuksek"], default="orta")
    ap.add_argument("--kesik", type=float, default=0.05,
                    help="Marka satırı görünmeyen kutu oranı (sentetik)")
    ap.add_argument("--tek-satir", action="store_true",
                    help="OCR metnini tek satıra indir (Yakup'un EasyOCR ham_metin biçimi)")
    ap.add_argument("--tohum", type=int, default=42)
    args = ap.parse_args()

    if not DB.exists():
        sys.exit("HATA: assets/db/drugs.db yok. Önce tools/build_drug_db.py çalıştırın.")
    by_barcode, brand_names = load_db()

    synthetic = args.sentetik is not None
    if synthetic:
        from synthetic_ocr import generate
        rows = generate(DB, args.sentetik, args.gurultu, args.kesik, args.tohum, args.tek_satir)
        name = f"sentetik_{args.gurultu}" + ("_teksatir" if args.tek_satir else "")
        title = (f"Sentetik ({args.sentetik} vaka, gürültü: {args.gurultu}"
                 + (", tek satır" if args.tek_satir else "") + ")")
    elif args.labels:
        rows = read_labels(args.labels)
        name = args.labels.stem
        title = args.labels.name
    else:
        ap.error("labels.csv yolu ya da --sentetik N verin.")

    print(f"{len(rows)} satır okundu.")
    cases = prepare(rows, by_barcode, brand_names)
    if not cases:
        sys.exit("Değerlendirilecek vaka yok.")

    meta, preds = predict(cases)
    threshold = float(meta.get("confident_score", 0.8))
    m, evaluated = evaluate(cases, preds, by_barcode, threshold)
    table = threshold_table(evaluated)

    report = build_report(title, m, evaluated, table, threshold, brand_names, synthetic)
    TESTSET.mkdir(parents=True, exist_ok=True)
    report_path = TESTSET / f"rapor_{name}.md"
    errors_path = TESTSET / f"hatalar_{name}.csv"
    report_path.write_text(report, encoding="utf-8")
    write_errors_csv(errors_path, evaluated, brand_names)

    print()
    print(report)
    print(f"Rapor : {report_path}")
    print(f"Hatalar: {errors_path}")


if __name__ == "__main__":
    main()
