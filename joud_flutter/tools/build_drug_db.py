"""TİTCK "Ruhsatlı Beşeri Tıbbi Ürünler Listesi" Excel dosyasını
uygulamanın cihazda kullanacağı SQLite veritabanına dönüştürür.

Kullanım:
    python tools/build_drug_db.py data/raw/<liste>.xlsx

Çıktı:
    assets/db/drugs.db

Liste her ay güncellenir: https://www.titck.gov.tr/dinamikmodul/85
Yeni listeyi indirip bu betiği tekrar çalıştırmak yeterlidir.
"""

import argparse
import sqlite3
import sys
import time
from datetime import datetime
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from turkish_text import extract_brand, normalize  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_OUT = ROOT / "assets" / "db" / "drugs.db"
# Dart eşleştirme testleri gerçek marka listesiyle çalışsın diye
# (testlerde sqflite olmadan kullanılabilir düz metin dosyası).
BRANDS_FIXTURE = ROOT / "test" / "fixtures" / "brand_norms.txt"

# Excel'deki başlıklar -> veritabanı sütunları
COLUMNS = {
    "BARKOD": "barcode",
    "ÜRÜN ADI": "name",
    "ETKİN MADDE": "active_ingredient",
    "ATC KODU": "atc_code",
    "RUHSAT SAHİBİ": "company",
}

SCHEMA = """
CREATE TABLE drugs (
    id                INTEGER PRIMARY KEY,
    barcode           TEXT,
    name              TEXT NOT NULL,   -- orijinal ürün adı (ekran/ses için)
    brand             TEXT NOT NULL,   -- marka adı, örn. "ONADRON"
    brand_norm        TEXT NOT NULL,   -- eşleştirme için normalleştirilmiş marka
    name_norm         TEXT NOT NULL,   -- eşleştirme için normalleştirilmiş tam ad
    active_ingredient TEXT,
    atc_code          TEXT,
    company           TEXT,
    suspended         INTEGER NOT NULL DEFAULT 0  -- 0: aktif, 1-3: askıda
);
CREATE INDEX idx_drugs_barcode    ON drugs(barcode);
CREATE INDEX idx_drugs_brand_norm ON drugs(brand_norm);

CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);

-- Kutuda markanın yanında yazan ama marka OLMAYAN kelimeler:
-- firma adları (abdi, ibrahim, sanofi...) ve etken maddeler (parasetamol...).
-- Eşleştirici bunlardan gelen eşleşmelerin puanını düşürür.
CREATE TABLE context_tokens (token TEXT PRIMARY KEY);
"""

# Dart testleri için bağlam kelimeleri listesi
CONTEXT_FIXTURE = ROOT / "test" / "fixtures" / "context_tokens.txt"


def context_tokens(df: pd.DataFrame) -> list[str]:
    """Firma ve etken madde sütunlarındaki 4+ harfli normalleştirilmiş kelimeler."""
    tokens: set[str] = set()
    for col in ("company", "active_ingredient"):
        for value in df[col].unique():
            for t in normalize(value).split():
                if len(t) >= 4 and not t.isdigit():
                    tokens.add(t)
    return sorted(tokens)


def find_header_row(raw: pd.DataFrame) -> int:
    """'BARKOD' başlığının bulunduğu satırı bulur (dosyanın üstünde başlık metni var)."""
    for i in range(min(10, len(raw))):
        if "BARKOD" in [str(v).strip() for v in raw.iloc[i].tolist()]:
            return i
    raise ValueError("Excel dosyasında 'BARKOD' başlığı bulunamadı. Liste formatı değişmiş olabilir.")


def find_suspension_column(columns: list[str]) -> str | None:
    """Askıya alınma durumu sütununun adı çok uzun bir açıklama; içeriğinden buluyoruz."""
    for c in columns:
        if "ASKIDA OLMAYAN" in str(c):
            return c
    return None


def clean_str(value) -> str:
    if value is None or (isinstance(value, float) and pd.isna(value)):
        return ""
    # Bazı hücrelerde bölünmez boşluk (\xa0) var.
    return str(value).replace("\xa0", " ").strip()


def clean_barcode(value) -> str:
    s = clean_str(value)
    if s.endswith(".0"):  # pandas sayıyı float okuyabilir
        s = s[:-2]
    return s if s.isdigit() else ""


def load_products(xlsx: Path) -> pd.DataFrame:
    raw = pd.read_excel(xlsx, sheet_name=0, header=None, dtype=object)
    header_row = find_header_row(raw)
    df = raw.iloc[header_row + 1:].copy()
    df.columns = [clean_str(c) for c in raw.iloc[header_row].tolist()]

    missing = [c for c in COLUMNS if c not in df.columns]
    if missing:
        raise ValueError(f"Eksik sütunlar: {missing}. Liste formatı değişmiş olabilir.")

    susp_col = find_suspension_column(list(df.columns))

    out = pd.DataFrame({
        "barcode": df["BARKOD"].map(clean_barcode),
        "name": df["ÜRÜN ADI"].map(clean_str),
        "active_ingredient": df["ETKİN MADDE"].map(clean_str),
        "atc_code": df["ATC KODU"].map(clean_str),
        "company": df["RUHSAT SAHİBİ"].map(clean_str),
        "suspended": (
            pd.to_numeric(df[susp_col], errors="coerce").fillna(0).astype(int)
            if susp_col else 0
        ),
    })
    out = out[out["name"] != ""]
    out["brand"] = out["name"].map(extract_brand)
    # Marka çıkarılamazsa (çok nadir) tam adı kullan.
    out.loc[out["brand"] == "", "brand"] = out["name"]
    out["brand_norm"] = out["brand"].map(normalize)
    out["name_norm"] = out["name"].map(normalize)
    return out.reset_index(drop=True)


def write_db(df: pd.DataFrame, out_path: Path, source_name: str) -> int:
    """Veritabanını yazar ve sürüm numarasını döndürür.

    Sürüm numarası (dakika cinsinden zaman damgası) hem veritabanının
    `PRAGMA user_version` değerine hem de yanındaki `drugs_version.txt`
    dosyasına yazılır. Uygulama bu ikisini karşılaştırarak cihazdaki
    eski kopyayı yenisiyle değiştirmesi gerekip gerekmediğini anlar.
    """
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if out_path.exists():
        out_path.unlink()
    version = int(time.time() // 60)
    con = sqlite3.connect(out_path)
    try:
        con.executescript(SCHEMA)
        con.execute(f"PRAGMA user_version = {version}")
        cols = ["barcode", "name", "brand", "brand_norm", "name_norm",
                "active_ingredient", "atc_code", "company", "suspended"]
        con.executemany(
            f"INSERT INTO drugs ({', '.join(cols)}) VALUES ({', '.join('?' * len(cols))})",
            df[cols].itertuples(index=False, name=None),
        )
        con.executemany("INSERT INTO context_tokens VALUES (?)",
                        [(t,) for t in context_tokens(df)])
        con.executemany("INSERT INTO meta VALUES (?, ?)", [
            ("source_file", source_name),
            ("built_at", datetime.now().isoformat(timespec="seconds")),
            ("row_count", str(len(df))),
            ("schema_version", "2"),
        ])
        con.commit()
        con.execute("VACUUM")
    finally:
        con.close()
    (out_path.parent / "drugs_version.txt").write_text(str(version), encoding="utf-8")
    return version


def main() -> None:
    ap = argparse.ArgumentParser(description="TİTCK ilaç listesini SQLite veritabanına dönüştürür.")
    ap.add_argument("xlsx", type=Path, help="TİTCK Excel dosyası")
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT, help="Çıktı .db dosyası")
    args = ap.parse_args()

    print(f"Okunuyor: {args.xlsx.name}")
    df = load_products(args.xlsx)
    version = write_db(df, args.out, args.xlsx.name)

    BRANDS_FIXTURE.parent.mkdir(parents=True, exist_ok=True)
    brands = sorted(set(df["brand_norm"]) - {""})
    BRANDS_FIXTURE.write_text("\n".join(brands) + "\n", encoding="utf-8")
    ctx = context_tokens(df)
    CONTEXT_FIXTURE.write_text("\n".join(ctx) + "\n", encoding="utf-8")
    print(f"Bağlam kelimesi     : {len(ctx)} (firma + etken madde)")

    size_mb = args.out.stat().st_size / 1024 / 1024
    print(f"Toplam ürün        : {len(df)}")
    print(f"Barkodu olan       : {(df['barcode'] != '').sum()}")
    print(f"Farklı marka sayısı: {df['brand_norm'].nunique()}")
    print(f"Askıda olan ürün   : {(df['suspended'] != 0).sum()}")
    print(f"Veritabanı         : {args.out} ({size_mb:.1f} MB)")
    print(f"Sürüm              : {version}")


if __name__ == "__main__":
    main()
