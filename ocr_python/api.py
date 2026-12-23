"""Yalnızca yerel geliştirme için OCR ve web ilaç kataloğu."""
import io
import sqlite3
from contextlib import closing
from functools import lru_cache
from pathlib import Path
from threading import Lock

import cv2
import numpy as np
from fastapi import FastAPI, HTTPException, Request, Response
from fastapi.concurrency import run_in_threadpool
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from PIL import Image, ImageOps
from starlette.middleware.gzip import GZipMiddleware

from ilac_ocr import goruntu_tara

app = FastAPI()
app.add_middleware(GZipMiddleware, minimum_size=4096)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[f"http://{host}:7357" for host in ("localhost", "127.0.0.1")],
    allow_methods=["POST", "GET"], allow_headers=["Content-Type"],
)
MAX_BYTES = 5 * 1024 * 1024
DB = Path(__file__).resolve().parents[1] / "assets/db/drugs.db"
model_lock = Lock()


def scan(data):
    if not model_lock.acquire(blocking=False):
        raise HTTPException(429, "Tarayıcı meşgul.")
    try:
        try:
            with Image.open(io.BytesIO(data), formats=["JPEG", "PNG"]) as photo:
                if photo.width * photo.height > 12_000_000:
                    raise HTTPException(413, "Görsel çok büyük.")
                photo.thumbnail((1600, 1600))
                rgb = ImageOps.exif_transpose(photo).convert("RGB")
        except (OSError, ValueError, Image.DecompressionBombError) as exc:
            raise HTTPException(422, "Fotoğraf okunamadı.") from exc
        result = goruntu_tara(cv2.cvtColor(np.asarray(rgb), cv2.COLOR_RGB2BGR))
        return {k: result[k] for k in ("ham_metin", "son_kullanma_tarihi", "tarih_kaynagi")}
    finally:
        model_lock.release()


@app.post("/ocr")
async def ocr(request: Request, response: Response):
    if request.headers.get("content-type") != "application/octet-stream":
        raise HTTPException(415, "İkili görsel bekleniyor.")
    data = bytearray()
    async for chunk in request.stream():
        if len(data) + len(chunk) > MAX_BYTES:
            raise HTTPException(413, "En fazla 5 MB.")
        data.extend(chunk)
    response.headers["Cache-Control"] = "no-store"
    return await run_in_threadpool(scan, data)


@app.get("/catalog")
def catalog():
    return Response(catalog_bytes(), media_type="application/json")


@lru_cache(maxsize=1)
def catalog_bytes():
    # Web'de sqflite yok. Aynı salt okunur kataloğu Joud'un Dart eşleştiricisine ver.
    with closing(sqlite3.connect(DB.as_uri() + "?mode=ro", uri=True)) as db:
        db.row_factory = sqlite3.Row
        return JSONResponse({
            "tokens": [r[0] for r in db.execute("SELECT token FROM context_tokens")],
            "drugs": [dict(r) for r in db.execute(
                "SELECT id, brand_norm, brand, name, barcode, active_ingredient, "
                "atc_code, company, suspended FROM drugs ORDER BY id")],
        }).body
