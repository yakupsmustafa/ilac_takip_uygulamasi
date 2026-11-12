import glob
import cv2
import easyocr

reader = easyocr.Reader(["tr", "en"], gpu=False)

def onisle(img):
    gri = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    gri = cv2.resize(gri, None, fx=1.5, fy=1.5, interpolation=cv2.INTER_CUBIC)
    clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    return clahe.apply(gri)

def oku(img, esik=0.4):
    return [m for _, m, g in reader.readtext(img) if g >= esik]

for yol in sorted(glob.glob("images/*.jpg"))[:5]:
    img = cv2.imread(yol)
    print("\n=====", yol)
    print("HAM    :", " | ".join(oku(img)))
    print("ONISLE :", " | ".join(oku(onisle(img))))