import glob
import cv2
import easyocr
from rapidfuzz import process, fuzz

# Test için küçük bir liste. Gerçek projede TİTCK ilaç listesi kullanılacak.
ILAC_LISTESI = ["ACTIFED", "ACTIGRIP", "ABIMONO", "SOLGAR", "BENAGOL"]

reader = easyocr.Reader(["tr", "en"], gpu=False)

def ilac_bul(yol, esik=0.3, min_skor=80):
    img = cv2.imread(yol)
    adaylar = []
    for _, metin, guven in reader.readtext(img):
        if guven < esik:
            continue
        # hem satırın tamamını hem tek tek kelimeleri dene
        adaylar.append(metin.upper())
        adaylar.extend(k.upper() for k in metin.split())

    en_iyi = None
    for aday in adaylar:
        sonuc = process.extractOne(aday, ILAC_LISTESI,
                                   scorer=fuzz.ratio, score_cutoff=min_skor)
        if sonuc and (en_iyi is None or sonuc[1] > en_iyi[2]):
            en_iyi = (aday, sonuc[0], sonuc[1])
    return en_iyi

for yol in sorted(glob.glob("images/*.jpg"))[:8]:
    s = ilac_bul(yol)
    if s:
        print(f"{yol}: OCR='{s[0]}' -> {s[1]} (skor {s[2]:.0f})")
    else:
        print(f"{yol}: eşleşme yok")