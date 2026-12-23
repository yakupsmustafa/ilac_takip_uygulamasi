"""Türkçe metin normalleştirme ve marka adı çıkarma.

ÖNEMLİ: Bu dosyadaki kurallar Dart tarafındaki
`lib/features/drug_match/turkish_text.dart` ile BİREBİR aynı olmalıdır.
İki tarafın aynı sonucu verdiği `tools/normalize_cases.json` içindeki
ortak test vakalarıyla kontrol edilir. Birinde değişiklik yaparsanız
diğerini ve test vakalarını da güncelleyin.
"""

import re

# Türkçe büyük/küçük harf dönüşümü: Python'un lower() fonksiyonu
# "I" harfini "i" yapar, oysa Türkçede "I" -> "ı", "İ" -> "i" olmalıdır.
_TR_LOWER = str.maketrans({"I": "ı", "İ": "i"})

# Eşleştirme için Türkçe karakterleri ASCII'ye indiriyoruz. OCR noktaları
# ve kuyrukları sık kaçırdığı için (ş -> s, ı -> i gibi) bu, eşleştirmeyi
# çok daha dayanıklı yapar. Ekranda/seste her zaman orijinal ad kullanılır.
_ASCII_FOLD = str.maketrans({
    "ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u",
    "â": "a", "î": "i", "û": "u",
})

_NON_ALNUM = re.compile(r"[^a-z0-9]+")

# Marka adından sonra gelen farmasötik form / birim kelimeleri.
# Ürün adında bu kelimelerden birine gelince marka adı biter.
# (Normalleştirilmiş, ASCII hâlleriyle yazılmıştır.)
FORM_WORDS = frozenset("""
    mg mcg g kg ml l iu ui ie unite
    tablet tb tabl kapsul kaps kap draje pastil
    surup suspansiyon solusyon cozelti emulsiyon eliksir
    enjeksiyonluk enjeksiyon infuzyon ampul flakon kartus
    krem merhem pomad jel losyon sampuan sprey damla
    toz granul saset efervesan film kapli cigneme
    supozituvar fitil ovul vajinal rektal oral nazal
    inhaler inhalasyon aerosol transdermal flaster
    iv im sc retard sr xr cr mr er od dt
    agizda dagilan uzatilmis salimli kontrollu degistirilmis
    cozeltisi solusyonu suspansiyonu iceren infuzyonluk setli setsiz
    sert yumusak enterik lak pellet centikli gargara goz kulak
    suppozituar sase poset
""".split())

# Sadece sayı / yüzde / noktalama içeren parça mı? ("%", "0,4", "%5", "%10")
_NUMERIC_ONLY = re.compile(r"^[%0-9.,/+\-]+$")

# İki rakam arasında OLMAYAN virgül (paket bilgisi ayırıcısı).
_PACKAGE_COMMA = re.compile(r"(?<!\d),|,(?!\d)")


def tr_lower(text: str) -> str:
    """Türkçe kurallarına göre küçük harfe çevirir (I -> ı, İ -> i)."""
    return text.translate(_TR_LOWER).lower()


def normalize(text: str) -> str:
    """Eşleştirme için metni normalleştirir.

    Adımlar:
      1. Türkçe küçük harf
      2. Türkçe karakterleri ASCII'ye indir (ş -> s, ı -> i ...)
      3. Harf/rakam dışındaki her şeyi boşluğa çevir
      4. Fazla boşlukları temizle
    """
    if not text:
        return ""
    t = tr_lower(text).translate(_ASCII_FOLD)
    t = _NON_ALNUM.sub(" ", t)
    return " ".join(t.split())


def extract_brand(product_name: str) -> str:
    """Ürün adından marka adını çıkarır.

    Örnekler:
      "ONADRON 0.75 MG TABLET, 100 TABLET"        -> "ONADRON"
      "AUGMENTIN BID 1000 MG FILM TABLET"          -> "AUGMENTIN BID"
      "% 0,4 LIDODEKS %5 DEKSTROZ İÇİNDE ..."      -> "LIDODEKS"

      "CALCIMAX-D3 1000 MG EFERVESAN TABLET"       -> "CALCIMAX-D3"

    Kural: Baştaki SADECE sayı/yüzde olan parçaları atla ("%", "0,4", "%5");
    sonra rakam içeren, parantezle başlayan ya da form kelimesi olan
    ilk parçaya kadar al. İlk parça harf+rakam karışıksa (CALCIMAX-D3)
    markanın parçası sayılır.
    """
    if not product_name:
        return ""
    # Virgülden sonrası genelde paket bilgisidir ("100 TABLET").
    # Ama ondalık virgülde ("0,4") kesmiyoruz: iki rakam arasındaki virgül hariç.
    head = _PACKAGE_COMMA.split(product_name, maxsplit=1)[0]
    tokens = head.split()

    brand_tokens: list[str] = []
    for tok in tokens:
        norm = normalize(tok)
        has_digit = any(ch.isdigit() for ch in tok)
        is_pct = tok.startswith("%")
        if not brand_tokens:
            if _NUMERIC_ONLY.match(tok) or not norm:
                continue
            if norm in FORM_WORDS:  # "MG", "ML" gibi birim asla marka olamaz
                continue
        else:
            if has_digit or is_pct or tok.startswith("(") or not norm:
                break
            if norm in FORM_WORDS:
                break
        brand_tokens.append(tok)

    return " ".join(brand_tokens).strip()
