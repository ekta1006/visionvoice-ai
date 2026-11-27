# VisionVoice AI

VisionVoice AI is a Flutter and FastAPI accessibility app prototype developed for the Scaler x Wispr Flow hackathon.

## Features

- Text recognition from images
- AI scene descriptions
- Object detection
- Text translation
- Read Aloud and Speak for Me
- Live captions
- Predefined voice commands
- Emergency Assistance (demonstration only; no real alerts sent)

## Language Support

The dashboard provides translations for 22 Indian languages, with English as a fallback.

Backend AI language support is limited to English, Hindi, and Marathi.

Dashboard translation coverage does not guarantee speech or AI support for every language.

## Architecture

- Frontend: Flutter and Dart
- Backend: Python and FastAPI
- OCR: EasyOCR and Tesseract
- Scene description: BLIP
- Object detection: YOLO11n
- AI features require a running Python backend.

## Backend Setup (Windows)

From the project root, run:

    cd backend
    .\venv\Scripts\python.exe -m uvicorn main:app --host 127.0.0.1 --port 8000

Health check: http://127.0.0.1:8000/api/v1/health
API documentation: http://127.0.0.1:8000/docs

The backend requires installed Python dependencies, OCR tools, and AI model files.

## Flutter Setup

From the project root, run:

    cd mobile_app
    flutter pub get
    flutter analyze
    flutter test
    flutter build apk --debug

Debug APK: mobile_app/build/app/outputs/flutter-apk/app-debug.apk

## Known Limitations

- The Android app requires a running Python backend.
- Backend AI languages: English, Hindi, and Marathi.
- Object detection and scene descriptions can be inaccurate.
- Device speech support is not yet verified.
- The voice assistant uses predefined commands.
- SOS is a demonstration only; no emergency alert is sent.
- Android phone testing is pending.

## Android Backend Connectivity

The app currently uses http://127.0.0.1:8000 for backend requests.
On Android, this address refers to the phone itself.
For USB development, run: adb reverse tcp:8000 tcp:8000
The Python backend must be running on the computer.
HTTP is enabled for development; production should use HTTPS.

## Verification Status

- Flutter static analysis: passed with zero issues.
- Flutter widget tests: 1 passed.
- Android debug APK: built successfully (211.01 MB).
- Backend health and API validation checks: passed.
- English OCR: passed on a generated test image.
- English-to-Hindi and English-to-Marathi translation: tested successfully.
- Scene description: accurate on one generated test image.
- Object detection: API worked, but incorrectly classified a cartoon car as a stop sign.
- Samsung Android end-to-end testing: pending.

Run from the project root using the backend Python environment.
.\backend\venv\Scripts\python.exe install_argos_hindi.py
 
 R u n   f r o m   t h e   p r o j e c t   r o o t   u s i n g   t h e   b a c k e n d   P y t h o n   e n v i r o n m e n t . 
 
 
