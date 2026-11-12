import os
from datasets import load_dataset

os.makedirs("images", exist_ok=True)
ds = load_dataset("mennox/Italian-OTC-medicines", split="train", streaming=True)

for i, ornek in enumerate(ds):
    if i == 0:
        print("Alanlar:", list(ornek.keys()))
    ornek["image"].convert("RGB").save(f"images/kutu{i+1}.jpg")
    if i == 19:
        break
print("Bitti")