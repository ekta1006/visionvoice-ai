
# Stage 1: Build the Flutter web dashboard
FROM ubuntu:24.04 AS flutter-build

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch 3.50.0 \
    https://github.com/flutter/flutter.git /opt/flutter

ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN flutter config --enable-web && flutter --version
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
