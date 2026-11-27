from functools import lru_cache
from io import BytesIO
from pathlib import Path

from fastapi import APIRouter, File, HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError
from ultralytics import YOLO

router = APIRouter()

MODEL_PATH = Path(__file__).resolve().parent / "yolo11n.pt"
MAX_IMAGE_SIZE = 10 * 1024 * 1024


@lru_cache(maxsize=1)
def load_detection_model():
    if not MODEL_PATH.is_file():
        raise FileNotFoundError("YOLO11n model weights are missing.")
    return YOLO(str(MODEL_PATH))


@router.post("/detect-objects")
def detect_objects(file: UploadFile = File(...)):
    if file.content_type not in (
        "image/jpeg",
        "image/png",
        "image/webp",
    ):
        raise HTTPException(
            status_code=400,
            detail="Upload a JPG, PNG, or WebP image.",
        )

    contents = file.file.read(MAX_IMAGE_SIZE + 1)

    if len(contents) > MAX_IMAGE_SIZE:
        raise HTTPException(
            status_code=413,
            detail="Image must be 10 MB or smaller.",
        )

    try:
        image = Image.open(BytesIO(contents))
        image.verify()
        image = Image.open(BytesIO(contents)).convert("RGB")
    except (UnidentifiedImageError, OSError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid image.",
        )

    try:
        model = load_detection_model()
        results = model.predict(
            source=image,
            conf=0.25,
            verbose=False,
        )

        objects = []

        for result in results:
            for box in result.boxes:
                class_id = int(box.cls.item())
                objects.append({
                    "object": model.names[class_id],
                    "confidence": float(box.conf.item()),
                })

        return {"objects": objects}

    except Exception as exc:
        print(f"Object detection error: {exc}")
        raise HTTPException(
            status_code=500,
            detail="Object detection failed.",
        )
