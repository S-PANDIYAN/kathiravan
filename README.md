# கதிரவன் — Kathiravan

> **AI-powered, offline-first smart farming assistant for rural Indian farmers (Tamil & English).**

Kathiravan unifies daily farm management, regional-language voice interaction, localized weather guidance, market price comparisons, crop concern tracking, and government scheme follow-ups into a single lightweight Android application backed by a FastAPI + Firebase sync service.

---

## Key Capabilities

- **Bilingual Onboarding & Auth (`Tamil` / `English`)**
  - Animated tractor splash screen, Tamil (`Tamil.ttf`) and English (`Outfit.ttf`, `Jakarta.ttf`) UI, guest mode, and optional Firebase Authentication (`lib/features/splash/`, `lib/features/login/`).
- **Offline-First Farm Workspace (`lib/core/workspace.dart`, `lib/features/farm/`)**
  - Manage farm fields, daily farming tasks, and local reminders (`lib/core/reminders.dart`) with local persistence (`flutter_secure_storage`) and revision-checked (`409`-safe) cloud sync.
- **Unified Farm Services (`lib/features/services/`)**
  - **Weather Advisory:** 5-day localized Indian town forecasts via `/advisory/weather` (Open-Meteo with 30-min cache and 24-hr stale fallback).
  - **Market Prices:** Mandi quote lookup via `/advisory/markets` (Agmarknet / `data.gov.in`) and net return comparison after transport/handling costs.
  - **Schemes & Insurance:** Guided portal access and deadline/follow-up reminders.
  - **Voice & Text Guidance:** Hands-free Q&A powered by `speech_to_text` and `flutter_tts`.
  - **Crop Concerns & Helpline:** Symptom note-taking, photo attachment (`image_picker`), and direct Kisan Call Centre access (`1800 180 1551`).
- **FastAPI + Firestore Sync Backend (`backend/`)**
  - Stateless API serving `/health`, `/ready`, `/v1/workspace` (`GET` / `PUT` with SHA-256 UID-derived document IDs and optimistic concurrency), and `/advisory/*`.
  - Locked-down [firestore.rules](backend/firestore.rules) denying direct client access while routing authenticated writes through the Admin SDK.

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Mobile App** | Flutter (`material_ui`), Dart `>=3.5.0`, Firebase Auth/Core, `flutter_secure_storage`, `flutter_tts`, `speech_to_text`, `image_picker`, `url_launcher`, `http` |
| **Backend API** | Python `3.12`, FastAPI, Uvicorn, Pydantic v2, `firebase-admin`, managed with `uv` |
| **Database & Auth** | Firebase Authentication, Cloud Firestore, Firebase Local Emulator Suite |
| **Containerization** | Docker & Docker Compose ([backend/compose.yaml](backend/compose.yaml)) |

---

## Project Structure

```text
Kathiravan/
├── android/                  # Android platform & Gradle configuration
├── assets/
│   ├── fonts/                # Bundled Jakarta, Outfit, and Noto Sans Tamil fonts
│   └── images/               # Bundled tractor & farmer portrait assets
├── backend/                  # FastAPI + Firebase Admin API (see backend/README.md)
│   ├── app/                  # main.py, advisory.py, workspace.py, firebase.py
│   ├── tests/                # Pytest unit & Firebase emulator integration tests
│   ├── compose.yaml
│   ├── Dockerfile
│   ├── firestore.rules
│   ├── pyproject.toml
│   └── uv.lock
├── lib/
│   ├── main.dart             # App bootstrap & optional Firebase initialization
│   ├── app/app.dart          # Root KathiravanApp session & auth state management
│   ├── core/                 # Theme, workspace store, reminders, API health check
│   └── features/
│       ├── splash/           # Entry splash screen
│       ├── login/            # Animated intro, sign-in & guest flow
│       ├── farm/             # Farm home, daily tasks & field editor
│       └── services/         # Weather, market, schemes/concerns & voice Q&A
├── test/                     # Flutter widget & API health tests
├── firebase.json             # Local Auth (9099) & Firestore (8080) emulator config
├── local.ps1                 # PowerShell helper for emulators, API & emulator tests
└── pubspec.yaml
```

---

## Getting Started

### Prerequisites
- **Flutter SDK** (`3.x` / Dart `>=3.5.0`) and **Android SDK** (for emulator or USB device)
- **Python 3.12** and **[uv](https://docs.astral.sh/uv/)** (for the backend)
- **Node.js / `npx` + Java 17+** (for the Firebase Local Emulator Suite)

---

### 1. Run the Flutter Mobile App

```powershell
# Fetch Dart/Flutter packages
flutter pub get

# Check code & run widget tests
flutter analyze
flutter test

# Launch on a connected Android device or running emulator
flutter run
```

To connect the debug app to a local Firebase Auth emulator (`demo-kathiravan`), pass your Firebase config via `--dart-define`:

```powershell
flutter run `
  --dart-define=FIREBASE_API_KEY=<api-key> `
  --dart-define=FIREBASE_APP_ID=<app-id> `
  --dart-define=FIREBASE_SENDER_ID=<sender-id> `
  --dart-define=FIREBASE_PROJECT_ID=demo-kathiravan
```

---

### 2. Run the Local Backend & Firebase Emulators

Use [local.ps1](local.ps1) in separate PowerShell terminals from the repository root:

```powershell
# Terminal 1: Start Firebase Auth (9099) and Firestore (8080) emulators
.\local.ps1 -Target emulators

# Terminal 2: Start the FastAPI server (127.0.0.1:8000)
.\local.ps1 -Target api
```

- API readiness check: `http://127.0.0.1:8000/ready`
- Interactive OpenAPI docs: `http://127.0.0.1:8000/docs`
- Optional environment variable for live Agmarknet market quotes: `DATA_GOV_IN_API_KEY`

For Docker Compose usage, workspace schema constraints, and production deployment guidelines, see [backend/README.md](backend/README.md).

---

## Running Tests

```powershell
# Flutter static analysis & tests
flutter analyze
flutter test

# Backend unit tests (from backend/)
cd backend
uv sync --python 3.12 --locked
uv run --locked pytest -q

# Backend Firebase emulator integration tests (with emulators running)
cd ..
.\local.ps1 -Target test
```
