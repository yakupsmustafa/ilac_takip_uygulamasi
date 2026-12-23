import re
from datetime import date

AYLAR = {"JAN": 1, "FEB": 2, "MAR": 3, "APR": 4, "MAY": 5, "JUN": 6,
         "JUL": 7, "AUG": 8, "SEP": 9, "OCT": 10, "NOV": 11, "DEC": 12,
         "OCA": 1, "ŞUB": 2, "NİS": 4, "HAZ": 6, "TEM": 7, "AĞU": 8,
         "EYL": 9, "EKİ": 10, "KAS": 11, "ARA": 12}

# SKT'yi işaret eden anahtar kelimeler (Türkçe, İngilizce, İtalyanca)
ANAHTAR = re.compile(
    r"\b(?:S\.?\s?K\.?\s?T\.?|EXP(?:IRY)?(?:\.?\s?DATE)?|"
    r"SON\s*KULLANMA(?:\s*TAR[İI]H[İI])?|USE\s*BY|BEST\s*BEFORE|SCAD(?:ENZA)?)(?![A-ZİĞÜŞÖÇ])")

AY_ADLARI = "|".join(AYLAR)

# (regex, ay/yıl çıkaran fonksiyon, sadece anahtar kelimenin yanında mı geçerli)
DESENLER = [
    # OCR, dikey SKT damgasındaki iki ayıracı da boşluk okuyabilir.
    (re.compile(r"^\s*[:.-]?\s*(?:0?[1-9]|[12]\d|3[01])\s+(0?[1-9]|1[0-2])\s+(20\d{2})\b"),
     lambda m: (int(m[2]), int(m[1])), True),
    # GG.AA.YYYY
    (re.compile(r"\b(\d{1,2})\s*[./\-]\s*(0?[1-9]|1[0-2])\s*[./\-]\s*(20\d{2})\b"),
     lambda m: (int(m[3]), int(m[2])), False),
    # AA/YYYY
    (re.compile(r"\b(0?[1-9]|1[0-2])\s*[./\-]\s*(20\d{2})\b"),
     lambda m: (int(m[2]), int(m[1])), False),
    # YYYY-AA
    (re.compile(r"\b(20\d{2})\s*[./\-:]\s*(0?[1-9]|1[0-2])\b"),
     lambda m: (int(m[1]), int(m[2])), False),
    # NOV 2027 / KASIM 2027
    (re.compile(rf"\b({AY_ADLARI})[A-ZİĞÜŞÖÇ]*[\s.\-/]*(20\d{{2}})\b"),
     lambda m: (int(m[2]), AYLAR[m[1]]), False),
    # AA/YY (belirsiz, sadece anahtar kelimenin yanında)
    (re.compile(r"\b(0?[1-9]|1[0-2])\s*[./\-]\s*(\d{2})\b"),
     lambda m: (2000 + int(m[2]), int(m[1])), True),
]

def duzelt(metin):
    # OCR sık sık rakam yanındaki 0'ı O okur: "1O/2026" -> "10/2026"
    return re.sub(r"(?<=\d)[Oo]|[Oo](?=\d)", "0", metin)

def tarih_bul(metin):
    m = duzelt(metin.upper())
    aylar = set()
    for etiket in ANAHTAR.finditer(m):
        # Etiketle tarih arasına parti veya üretim bilgisi giremez.
        pencere = m[etiket.end():].lstrip(" \t\n\r.:-")
        for desen, cevir, _ in DESENLER:
            bulunan = desen.match(pencere)
            if not bulunan:
                continue
            yil, ay = cevir(bulunan)
            if len(bulunan.groups()) == 3 or desen is DESENLER[0][0]:
                try:
                    date(yil, ay, int(re.match(r"\d+", pencere)[0]))
                except ValueError:
                    return None, "belirsiz"
            aylar.add((yil, ay))
            break
    if len(aylar) > 1:
        return None, "belirsiz"
    if aylar:
        yil, ay = aylar.pop()
        return f"{yil}-{ay:02d}", "anahtar"
    for desen, cevir, sadece_anahtar in DESENLER:
        if not sadece_anahtar and (bulunan := desen.search(m)):
            yil, ay = cevir(bulunan)
            return f"{yil}-{ay:02d}", "genel"
    return None, None

def suresi_gecmis(yyyy_mm):
    # SKT, ayın sonuna kadar geçerli sayılır
    yil, ay = map(int, yyyy_mm.split("-"))
    bugun = date.today()
    return (yil, ay) < (bugun.year, bugun.month)

if __name__ == "__main__":
    testler = [
        "SKT: 11/2027 LOT: A1234",
        "EXP 03.2028",
        "Son Kullanma Tarihi 15.06.2027",
        "S.K.T. 1O/2026",
        "EXP NOV 2027",
        "SCAD 05/28",
        "LOT 123 2027-09",
        "ABIMONO 600 MG",
    ]
    for t in testler:
        sonuc, kaynak = tarih_bul(t)
        durum = ""
        if sonuc:
            durum = "SÜRESİ GEÇMİŞ" if suresi_gecmis(sonuc) else "geçerli"
        print(f"{t!r:40} -> {sonuc} ({kaynak}) {durum}")
