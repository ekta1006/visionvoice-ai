
# Stage 1: Build the Flutter web dashboard
FROM ghcr.io/cirruslabs/flutter:stable AS flutter-build

WORKDIR /src/mobile_app

COPY mobile_app/ ./

RUN flutter pub get && flutter build web --release

# Stage 2: Run the FastAPI backend
FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    libglib2.0-0 \
    libgl1 \
    tesseract-ocr \
    && rm -rf /var/lib/apt/lists/*

COPY backend/requirements-docker.txt /app/backend/requirements-docker.txt

RUN python -m pip install --no-cache-dir -r /app/backend/requirements-docker.txt

COPY backend /app/backend

# Include the compiled Flutter dashboard
COPY --from=flutter-build /src/mobile_app/build/web /app/mobile_app/build/web

EXPOSE 8000

CMD ["uvicorn", "backend.main:app", "--host", "0.0.0.0", "--port", "8000"]
