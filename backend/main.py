import os
from fastapi.staticfiles import StaticFiles
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.responses import FileResponse
from pydantic import BaseModel
from deep_translator import MyMemoryTranslator
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image, UnidentifiedImageError

import easyocr
import io
import numpy as np

from backend.object_detection import router as object_detection_router
from backend.scene_description import router as scene_description_router

app = FastAPI(title="VisionVoice AI")

app.include_router(object_detection_router)
app.include_router(scene_description_router)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000",
        "http://127.0.0.1:3000",
        "http://localhost:3002",
        "http://127.0.0.1:3002",
        "http://127.0.0.1:3010",
        "http://localhost:3010",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
    ],
    allow_methods=["*"],
    allow_headers=["*"],
)

LANGUAGES = {
    "en": ["en"],
    "hi": ["hi", "en"],
    "mr": ["mr", "en"],
}

readers = {}


@app.get("/")
def home():
    index_file = "/app/mobile_app/build/web/index.html"

    if not os.path.isfile(index_file):
        raise HTTPException(
            status_code=503,
            detail="Flutter dashboard not found",
        )

    return FileResponse(index_file)

@app.get("/api/v1/health")
def health():
    return {
        "success": True,
        "backend": "online",
    }


@app.get("/languages")
def get_languages():
    return {
        "languages": [
            {"code": "en", "name": "English"},
            {"code": "hi", "name": "Hindi"},
            {"code": "mr", "name": "Marathi"},
        ]
    }


@app.post("/recognize-text")
async def recognize_text(
    file: UploadFile = File(...),
    language: str = Form("en"),
):
    if language not in LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported language",
        )

    image_bytes = await file.read()

    if len(image_bytes) > 10 * 1024 * 1024:
        raise HTTPException(
            status_code=413,
            detail="Image must be smaller than 10 MB",
        )

    try:
        image = Image.open(io.BytesIO(image_bytes))
        image.verify()

        image = Image.open(
            io.BytesIO(image_bytes)
        ).convert("RGB")

        image_array = np.array(image)

    except (UnidentifiedImageError, OSError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid image",
        )

    if language not in readers:
        readers[language] = easyocr.Reader(
            LANGUAGES[language],
            gpu=False,
        )

    results = readers[language].readtext(
        image_array,
        detail=0,
        paragraph=True,
    )

    return {
        "text": "\n\n".join(results),
        "language": language,
    }


class TranslationRequest(BaseModel):
    text: str
    source_language: str = "auto"
    target_language: str


TRANSLATION_LANGUAGES = {
    "en": "English",
    "hi": "Hindi",
    "mr": "Marathi",
}


@app.post("/translate")
def translate_text(request: TranslationRequest):
    text = request.text.strip()

    if not text:
        raise HTTPException(
            status_code=400,
            detail="Please enter text to translate",
        )

    if len(text) > 3000:
        raise HTTPException(
            status_code=400,
            detail="Text must be 3000 characters or fewer",
        )

    if request.target_language not in TRANSLATION_LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported target language",
        )

    if (
        request.source_language != "auto"
        and request.source_language not in TRANSLATION_LANGUAGES
    ):
        raise HTTPException(
            status_code=400,
            detail="Unsupported source language",
        )

    try:
        translated = MyMemoryTranslator(
            source={
                "auto": "auto",
                "en": "en-GB",
                "hi": "hi-IN",
                "mr": "mr-IN",
            }[request.source_language],
            target={
                "en": "en-GB",
                "hi": "hi-IN",
                "mr": "mr-IN",
            }[request.target_language],
        ).translate(text)

    except Exception:
        raise HTTPException(
            status_code=503,
            detail="Translation service unavailable. Check your internet connection.",
        )

    return {
        "success": True,
        "original_text": text,
        "translated_text": translated,
        "source_language": request.source_language,
        "target_language": request.target_language,
    }


from pathlib import Path
from fastapi.staticfiles import StaticFiles

web_dir = Path("/app/mobile_app/build/web")

if not web_dir.is_dir():
    web_dir = Path(__file__).resolve().parent.parent / "mobile_app" / "build" / "web"

app.mount(
    "/",
    StaticFiles(directory=str(web_dir), html=True),
    name="flutter",
)