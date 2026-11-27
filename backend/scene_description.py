
from functools import lru_cache
import io

import torch
from fastapi import APIRouter, File, HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError
from transformers import BlipProcessor, BlipForConditionalGeneration

router = APIRouter()

MODEL_NAME = "Salesforce/blip-image-captioning-base"


@lru_cache(maxsize=1)
def load_model():
    processor = BlipProcessor.from_pretrained(MODEL_NAME)
    model = BlipForConditionalGeneration.from_pretrained(MODEL_NAME)
    model.eval()
    return processor, model


@router.post("/describe-scene")
def describe_scene(file: UploadFile = File(...)):
    if file.content_type not in (
        "image/jpeg",
        "image/png",
        "image/webp",
    ):
        raise HTTPException(
            status_code=400,
            detail="Upload a JPG, PNG, or WebP image.",
        )

    contents = file.file.read(10 * 1024 * 1024 + 1)

    if len(contents) > 10 * 1024 * 1024:
        raise HTTPException(
            status_code=413,
            detail="Image must be 10 MB or smaller.",
        )

    try:
        image = Image.open(io.BytesIO(contents))
        image.verify()
        image = Image.open(io.BytesIO(contents)).convert("RGB")
    except (UnidentifiedImageError, OSError, ValueError):
        raise HTTPException(
            status_code=400,
            detail="Invalid image.",
        )

    try:
        processor, model = load_model()

        inputs = processor(
            images=image,
            return_tensors="pt",
        )

        with torch.inference_mode():
            output = model.generate(
                **inputs,
                max_new_tokens=25,
                num_beams=3,
                no_repeat_ngram_size=3,
                repetition_penalty=1.5,
            )

        description = processor.decode(
            output[0],
            skip_special_tokens=True,
        )

        description = description.strip()

        words = description.lower().split()
        if not words or (
            len(words) >= 6
            and len(set(words)) <= 2
        ):
            raise HTTPException(
                status_code=503,
                detail="Unable to generate a reliable scene description.",
            )

        return {
            "description": description,
            "language": "en",
        }

    except HTTPException:
        raise
    except Exception as exc:
        print(f"Scene description error: {exc}")
        raise HTTPException(
            status_code=500,
            detail="Scene description failed.",
        )
