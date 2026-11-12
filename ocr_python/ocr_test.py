import sys
import easyocr

yol = sys.argv[1] if len(sys.argv) > 1 else "images/kutu1.jpg"

# Türkçe + İngilizce (kutularda EXP, LOT gibi İngilizce ifadeler de oluyor)
reader = easyocr.Reader(["tr", "en"], gpu=False)

sonuclar = reader.readtext(yol)

print(f"\n--- {yol} ---")
for kutu, metin, guven in sonuclar:
    print(f"{guven:.2f} | {metin}")

print("\n--- Tüm metin ---")
print(" ".join(m for _, m, _ in sonuclar))