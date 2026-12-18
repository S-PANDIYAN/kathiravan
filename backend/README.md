# Kathiravan API

Run commands from `backend/` in PowerShell. Use Python 3.12 and uv.

## Local development

Start Firebase Auth and Firestore emulators separately for `demo-kathiravan`.
Point the root Firebase configuration at `backend/firestore.rules` for Firestore rules.
The API does not start emulators or provision databases.

```powershell
uv sync --python 3.12 --locked
$env:FIREBASE_PROJECT_ID = 'demo-kathiravan'
$env:FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
uv run --locked uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Use `Invoke-RestMethod http://127.0.0.1:8000/ready` in another terminal. `/health`
checks only the API process. `/ready` reads `probes/readiness` without writing it;
a successful read (including a missing document) returns `{"status":"ok","database":"connected"}`.
Configuration and read failures return 503. See `/docs` for all routes.

For Docker Desktop, use the following **instead** of the host API commands if the
host emulators are reachable via `host.docker.internal`. Container loopback is not
host loopback. Prefer the host API above if the emulators are loopback-only.

```powershell
$env:FIREBASE_PROJECT_ID = 'demo-kathiravan'
$env:FIRESTORE_EMULATOR_HOST = 'host.docker.internal:8080'
$env:FIREBASE_AUTH_EMULATOR_HOST = 'host.docker.internal:9099'
docker compose up --build api
```

## Workspace

Send `Authorization: Bearer <Firebase ID token>` on both requests. The server
derives the document ID from the SHA-256 hash of the verified UID, never from
client-supplied identity fields. Missing or invalid tokens return 401.

- `GET /v1/workspace` returns `{"revision":0,"data":{}}` until the first save.
- `PUT /v1/workspace` with `Content-Type: application/json` replaces the entire
  workspace. Example: `{"revision":0,"data":{"fields":[{"name":"East"}]}}`.
  The Firestore transaction checks the submitted revision and returns the same
  shape with revision incremented. On 409, read again and reconcile before saving.
- Only `revision` (nonnegative integer) and `data` (object) are accepted at the
  top level. Nested JSON is schema-free, including nested arrays. Data is stored
  as a JSON string alongside the revision. Maximum 32 container levels including
  `data`, finite numbers only, 512 KiB each for the UTF-8 request and compact data.
  Invalid input returns 422, oversized input 413, and wrong media type 415.

## Tests

```powershell
uv run --locked pytest -q
```

For the opt-in test, use the three **host** environment variables above with both
emulators running. The test uses FastAPI in-process, signs up two fresh anonymous
users via Auth REST, and checks readiness, saves, stale writes and user isolation.
It does not clear emulator data.

```powershell
$env:RUN_FIREBASE_EMULATOR_TESTS = '1'
uv run --locked pytest -q tests/test_emulator.py
Remove-Item Env:RUN_FIREBASE_EMULATOR_TESTS
```

## Production

Never set either emulator host in production: Auth emulator tokens are unsigned.
Set `FIREBASE_PROJECT_ID` (or `GOOGLE_CLOUD_PROJECT`) to the real Firebase project,
use Application Default Credentials via a least-privilege runtime identity, and
serve the API over HTTPS. Do not put credentials in source, images or clients.
Deploy `firestore.rules` to deny direct client access; the Admin SDK uses IAM and
bypasses client rules. The API requires both emulators together for demo mode.
