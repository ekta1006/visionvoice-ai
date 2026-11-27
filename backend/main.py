from backend.object_detection import detect_objects

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from pydantic import BaseModel
from deep_translator import MyMemoryTranslator
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image, UnidentifiedImageError

import easyocr
import io
import numpy as np

app = FastAPI(title="VisionVoice AI")
app.add_api_route(
    "/detect-objects",
    detect_objects,
    methods=["POST"],
)
from backend.scene_description import describe_scene

app.add_api_route(
    "/describe-scene",
    describe_scene,
    methods=["POST"],
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000",
        "http://127.0.0.1:3000",
        "http://localhost:3002",
        "http://127.0.0.1:3002",
        "http://127.0.0.1:3010",
        "http://localhost:3010",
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

    if language == "en":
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
        recognized_text = "\n\n".join(results)

    else:
        import pytesseract

        import os
        import shutil
        from pathlib import Path

        tesseract_path = os.environ.get("TESSERACT_CMD")

        if not tesseract_path:
            tesseract_path = shutil.which("tesseract")

        if not tesseract_path:
            for candidate in (
                r"C:\Program Files\Tesseract-OCR\tesseract.exe",
                r"C:\Program Files\study\tesseract.exe",
                r"C:\Program Files (x86)\Tesseract-OCR\tesseract.exe",
            ):
                if Path(candidate).is_file():
                    tesseract_path = candidate
                    break

        if not tesseract_path or not Path(tesseract_path).is_file():
            raise HTTPException(
                status_code=503,
                detail="Tesseract OCR is not installed or configured.",
            )

        pytesseract.pytesseract.tesseract_cmd = tesseract_path

        recognized_text = pytesseract.image_to_string(
            image,
            lang={"hi": "hin", "mr": "mar"}[language],
            config="--psm 3",
        ).strip()

    return {
        "text": recognized_text,
        "language": language,
    }


TRANSLATION_LANGUAGES = {
    "en": "English",
    "hi": "Hindi",
    "mr": "Marathi",
}


class TranslationRequest(BaseModel):
    text: str
    source_language: str = "auto"
    target_language: str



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

    source_language = request.source_language

    if source_language == "auto":
        try:
            from langdetect import detect, DetectorFactory
            DetectorFactory.seed = 0
            source_language = detect(text)
        except Exception:
            raise HTTPException(
                status_code=400,
                detail="Could not detect the language. Select it manually.",
            )

        if source_language not in TRANSLATION_LANGUAGES:
            raise HTTPException(
                status_code=400,
                detail="Detected language is unsupported. Select it manually.",
            )

    codes = {
        "en": "en-GB",
        "hi": "hi-IN",
        "mr": "mr-IN",
    }

    try:
        if source_language == "en" and request.target_language == "hi":
            import argostranslate.translate

            translated = argostranslate.translate.translate(
                text, "en", "hi"
            )
        else:
            translated = MyMemoryTranslator(
                source=codes[source_language],
                target=codes[request.target_language],
            ).translate(text)
    except Exception:
        raise HTTPException(
            status_code=503,
            detail="Translation provider unavailable. Please try again later.",
        )

    return {
        "success": True,
        "original_text": text,
        "translated_text": translated,
        "source_language": source_language,
        "target_language": request.target_language,
    }




# Serve the compiled Flutter web application.
from pathlib import Path
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

WEB_DIR = Path(__file__).resolve().parent.parent / "mobile_app" / "build" / "web"

if WEB_DIR.is_dir():
    app.mount("/assets", StaticFiles(directory=WEB_DIR / "assets"), name="flutter-assets")

    @app.get("/", include_in_schema=False)
    def flutter_home():
        return FileResponse(WEB_DIR / "index.html")

    @app.get("/{file_path:path}", include_in_schema=False)
    def flutter_files(file_path: str):
        requested_file = (WEB_DIR / file_path).resolve()

        if requested_file.is_relative_to(WEB_DIR.resolve()) and requested_file.is_file():
            return FileResponse(requested_file)

        return FileResponse(WEB_DIR / "index.html")

