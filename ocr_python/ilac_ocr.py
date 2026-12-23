import json
import sys

import cv2
import easyocr
from rapidfuzz import process, fuzz

from tarih_ayristir import ANAHTAR, tarih_bul, suresi_gecmis

# Test listesi. Sonra TİTCK listesiyle değişecek.
ILAC_LISTESI = ["ACTIFED", "ACTIGRIP", "ABIMONO", "SOLGAR", "BENAGOL"]

reader = easyocr.Reader(["tr", "en"], gpu=False)


def tara(yol, ad_esik=0.3, tarih_esik=0.2, min_skor=80):
    img = cv2.imread(yol)
    if img is None:
        return {"hata": f"görsel okunamadı: {yol}"}
    return goruntu_tara(img, ad_esik, tarih_esik, min_skor)


def goruntu_tara(img, ad_esik=0.3, tarih_esik=0.2, min_skor=80):
    sonuclar = reader.readtext(img)

    # İlaç adı: yüksek güvenli satırlar + kelimeleri, listeyle bulanık eşleştir
    adaylar = []
    for _, metin, guven in sonuclar:
        if guven >= ad_esik:
            adaylar.append(metin.upper())
            adaylar.extend(k.upper() for k in metin.split())

    en_iyi = None
    for aday in adaylar:
        s = process.extractOne(aday, ILAC_LISTESI,
                               scorer=fuzz.ratio, score_cutoff=min_skor)
        if s and (en_iyi is None or s[1] > en_iyi[1]):
            en_iyi = (s[0], s[1])

    # Tarih: SKT satırı düşük güvenli okunabildiği için eşik daha düşük
    tam_metin = "\n".join(m for _, m, g in sonuclar if g >= tarih_esik)
    tarih, kaynak = tarih_bul(tam_metin)

    # Yan yüzdeki damga genellikle ön yüze göre dikeydir. Yalnızca
    # etiketli tarihleri kabul et, kısıtlı alfabeyi marka metnine katma.
    if kaynak not in ("anahtar", "belirsiz"):
        for yon in (cv2.ROTATE_90_COUNTERCLOCKWISE, cv2.ROTATE_90_CLOCKWISE):
            satirlar = reader.readtext(
                cv2.rotate(img, yon), mag_ratio=1.5,
                allowlist="SsKkTtEXPe xp:.0123456789/-")
            damga = " ".join(m for _, m, g in satirlar
                             if g >= tarih_esik or (g >= 0.1 and ANAHTAR.fullmatch(m.upper())))
            aday, etiket = tarih_bul(damga)
            if etiket in ("anahtar", "belirsiz"):
                tarih, kaynak = aday, etiket
                break

    return {
        "ilac_adi": en_iyi[0] if en_iyi else None,
        "ilac_skoru": round(en_iyi[1]) if en_iyi else None,
        "son_kullanma_tarihi": tarih,
        "tarih_kaynagi": kaynak,
        "suresi_gecmis": suresi_gecmis(tarih) if tarih else None,
        "ham_metin": tam_metin,
    }


if __name__ == "__main__":
    yol = sys.argv[1] if len(sys.argv) > 1 else "images/kutu11.jpg"
    print(json.dumps(tara(yol), ensure_ascii=False, indent=2))
