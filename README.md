# VisionVoice AI

VisionVoice AI is a Flutter and FastAPI accessibility assistant prototype developed for the Scaler x Wispr Flow hackathon.

## Features

- **Text Recognition:** Extract text from images using OCR.
- **Scene Description:** Generate image descriptions using BLIP.
- **Object Detection:** Identify objects using YOLO11n.
- **Translation:** Translate supported text between languages.
- **Speak for Me:** Convert typed text into speech.
- **Live Captions:** Display recognized speech as text.
- **Read Aloud:** Speak recognized or supplied text.
- **Voice Assistant:** Respond to predefined voice commands.
- **Emergency Assistance:** Demonstration interface only; does not send real emergency alerts.

## Technology

- **Frontend:** Flutter and Dart
- **Backend:** Python and FastAPI
- **Object detection:** Ultralytics YOLO11n
- **Scene descriptions:** Hugging Face BLIP
- **OCR:** EasyOCR and Tesseract
- **Translation:** Python translation libraries
- **Speech:** Device speech services where supported

## Quick Start — Docker Backend

Requirements: Docker Engine or Docker Desktop with Docker Compose.

From the repository root:

```bash
docker compose up --build
```

After startup, open:

- API documentation: http://localhost:8000/docs
- Health endpoint: http://localhost:8000/api/v1/health

**Important:** Docker currently starts the backend API only, not the Flutter application dashboard.

The first Docker build may take considerable time because of AI dependencies. Some models may require internet access for their initial download.

**Docker build and runtime have not yet been verified.**

## Run the Flutter Application

Install Flutter and its required platform development tools.

From the repository root:

```bash
cd mobile_app
flutter pub get
flutter run
```

For an Android APK:

```bash
flutter build apk --debug
```

The APK will be created at:

`mobile_app/build/app/outputs/flutter-apk/app-debug.apk`

The Android application requires a running backend for its server-based AI features.

## Connect an Android Phone to the Backend

The current development configuration uses:

`http://127.0.0.1:8000`

On Android, this address normally refers to the phone itself.

For a USB-connected Android device with USB debugging enabled, run:

```bash
adb reverse tcp:8000 tcp:8000
```

Keep the backend running on your computer while using the app.

This setup is intended for local development. It is not a publicly deployed service.

## Language Support

The dashboard contains translations for 22 Indian languages, with English fallback.

Backend language functionality is more limited, primarily covering English, Hindi, and Marathi.

Dashboard translations do not guarantee full speech, OCR, or AI support in every language.

## Verification Status

- Flutter static analysis previously passed.
- Flutter widget tests previously passed.
- Android debug APK was built.
- Backend health checks passed in local development.
- English OCR and selected translation functions were tested.
- Scene description was tested on a sample image.
- Object detection was tested, but accuracy issues were observed.
- Speak for Me and Live Captions were tested on a Samsung Android device.
- Other Android features require additional end-to-end verification.
- Docker startup has not been tested.

These results describe development tests, not comprehensive production validation.

## Known Limitations

- The Flutter dashboard does not start automatically with Docker Compose.
- AI features require a running backend.
- Some AI models may download files during their first use.
- Object detection and scene descriptions may be inaccurate.
- Speech recognition and synthesis depend on device capabilities.
- The voice assistant supports predefined commands rather than unrestricted conversation.
- Emergency Assistance is a demonstration only; no real alerts are sent.
- No production deployment, uptime guarantee, or security audit has been completed.

## Project Structure

```text
visionvoice-ai/
├── backend/
│   ├── main.py
│   ├── object_detection.py
│   ├── scene_description.py
│   └── requirements-docker.txt
├── mobile_app/
│   ├── lib/
│   ├── android/
│   └── pubspec.yaml
├── Dockerfile
├── docker-compose.yml
└── README.md
```

## Project Status

Hackathon prototype under active development. The Docker-based backend and complete Android feature set require further testing before they can be described as fully reproducible.