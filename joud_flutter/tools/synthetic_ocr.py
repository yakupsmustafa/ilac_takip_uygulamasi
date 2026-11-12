"""Sentetik (yapay) OCR test verisi üretici.

Gerçek fotoğraflar ve Yakup'un OCR'ı hazır olana kadar eşleştirmeyi ölçmek
ve güven eşiğini ayarlamak için kullanılır. TİTCK listesinden rastgele
ilaçlar seçer, kutu üzerindeki yazılara benzer bir metin kurar ve OCR'nin
yaptığı tipik hataları ekler (O->0, I->1, harf düşmesi, Türkçe nokta kaybı...).

UYARI: Bu sonuçlar GERÇEK doğruluk DEĞİLDİR. Raporda "sentetik" olarak
belirtilmeli; asıl doğruluk gerçek kutu fotoğraflarıyla ölçülür.
"""

import random
import re
import sqlite3
import string
from pathlib import Path

# Evde kullanılan formlar (serum, ampul vb. hastane ürünleri hariç)
HOME_FORMS = re.compile(
    r"\b(tablet|kapsul|surup|damla|krem|merhem|saset|efervesan|jel|sprey|draje|pastil)\b")

WARNINGS = [
    "Reçete ile satılır.",
    "Reçetesiz satılır.",
    "Çocukların göremeyeceği, erişemeyeceği yerlerde ve ambalajında saklayınız.",
    "25°C altındaki oda sıcaklığında saklayınız.",
    "Kullanmadan önce kullanma talimatını okuyunuz.",
    "Ağızdan kullanılır.",
    "Işıktan ve nemden koruyunuz.",
]

# OCR'nin sık karıştırdığı karakterler
CONFUSE = {
    "O": "0", "o": "0", "0": "O", "I": "1", "i": "1", "l": "1", "1": "l",
    "S": "5", "s": "5", "5": "S", "B": "8", "8": "B", "Z": "2", "G": "6",
    "E": "F", "C": "G", "U": "V", "D": "O", "e": "c", "n": "h",
    # Türkçe karakterlerde nokta/kuyruk kaybı
    "İ": "I", "Ş": "S", "Ç": "C", "Ğ": "G", "Ü": "U", "Ö": "O",
    "ı": "i", "ş": "s", "ç": "c", "ğ": "g", "ü": "u", "ö": "o",
}

NOISE_RATES = {"az": 0.02, "orta": 0.05, "yuksek": 0.10}

_PACKAGE_COMMA = re.compile(r"(?<!\d),|,(?!\d)")


def add_noise(text: str, rate: float, rng: random.Random) -> str:
    out = []
    for ch in text:
        if ch == "\n" or ch == " " or rng.random() >= rate:
            out.append(ch)
            continue
        r = rng.random()
        if r < 0.55 and ch in CONFUSE:
            out.append(CONFUSE[ch])          # karıştırma
        elif r < 0.75:
            pass                             # harf düştü
        elif r < 0.85:
            out.append(ch + " ")             # kelime bölündü
        elif r < 0.95:
            out.append(rng.choice(string.ascii_uppercase))  # rastgele harf
        else:
            out.append(ch * 2)               # çift okundu
    return "".join(out)


def box_text(name: str, brand: str, ingredient: str, company: str,
             rng: random.Random, cut_brand: bool) -> str:
    """Bir ilaç kutusunun ön ve yan yüzünde yazanlara benzer metin."""
    rest = name[len(brand):] if name.upper().startswith(brand.upper()) else name
    parts = _PACKAGE_COMMA.split(rest, maxsplit=1)
    form = parts[0].strip(" ,")
    pack = parts[1].strip() if len(parts) > 1 else ""

    lines = [form, ingredient, pack, *rng.sample(WARNINGS, 2), company]
    if not cut_brand:
        lines.insert(0 if rng.random() < 0.7 else rng.randrange(len(lines) + 1), brand)
        if rng.random() < 0.5:  # yan yüzde marka tekrar yazar
            lines.append(f"{brand} {form}")
    return "\n".join(l for l in lines if l)


def generate(db_path: Path, n: int, noise: str, cut: float, seed: int,
             single_line: bool = False) -> list[dict]:
    """[single_line]: Yakup'un EasyOCR çıktısındaki gibi (ham_metin) tüm
    satırları boşlukla birleştirir; satır bilgisi kaybolur."""
    rng = random.Random(seed)
    con = sqlite3.connect(db_path)
    rows = con.execute(
        "SELECT barcode, name, brand, brand_norm, name_norm, active_ingredient, company "
        "FROM drugs WHERE suspended = 0 AND length(brand_norm) >= 4 ORDER BY id").fetchall()
    con.close()

    # Her markadan tek ürün (aynı markanın paketleri sonucu şişirmesin)
    by_brand: dict[str, tuple] = {}
    for r in rows:
        if HOME_FORMS.search(r[4]) and r[3] not in by_brand:
            by_brand[r[3]] = r
    pool = list(by_brand.values())
    rng.shuffle(pool)

    rate = NOISE_RATES[noise]
    cases = []
    for i, (barcode, name, brand, _bn, _nn, ingredient, company) in enumerate(pool[:n]):
        cut_brand = rng.random() < cut
        clean = box_text(name, brand, ingredient, company, rng, cut_brand)
        noisy = add_noise(clean, rate, rng)
        if single_line:
            noisy = " ".join(noisy.split("\n"))
        note = f"sentetik gürültü={noise}"
        if single_line:
            note += " tek-satır"
        if cut_brand:
            note += " marka-kesik"
        cases.append({
            "photo": f"sentetik_{i + 1:04d}",
            "true_barcode": barcode,
            "true_name": name,
            "true_expiry": "",
            "ocr_text": noisy,
            "ocr_barcode": "",
            "ocr_expiry": "",
            "note": note,
        })
    return cases
