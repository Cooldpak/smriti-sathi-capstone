# Smriti Sathi

Smriti Sathi is a proposed cognitive engagement and memory assistance platform for older adults, with particular attention to low-connectivity settings in Northeast India. It combines caregiver-managed profiles and reminders with activity sessions, transparent adaptive levels, and engagement summaries. It is **not** a diagnostic or treatment system.

## Current implementation

This repository provides a FastAPI backend, an early Flutter patient interface, and a browser caregiver dashboard. The mobile app supports patient login through caregiver-generated one-time claim codes, ten activities across web and mobile, an SQLite session queue, synchronization retries, and reminder listing/completion. The dashboard supports caregiver login, patient profiles and claim codes, activity summaries, reminders, and missed-reminder alerts. SQLite is the zero-setup development database; `DATABASE_URL` can point SQLAlchemy at PostgreSQL.

The clinician/admin portals, scheduled local notifications, recurring reminder generation, inactivity/performance alerts, full deployment hardening, and complete accessibility/localization review remain incomplete. The screens support English and Hindi labels, but speech functions and complete Hindi content are not implemented. The diagrams describe the planned architecture and should not be read as proof all components exist.

## Run locally

Requires Python 3.9+ and pip. From the repository root:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
# Set JWT_SECRET to a fresh random value in .env before use outside a local demo.
python -m alembic upgrade head
uvicorn backend.app.main:app --reload
```

Open `http://127.0.0.1:8000/docs` for the API. Serve the caregiver dashboard from a second terminal with `python -m http.server 8080 --directory dashboard`, then open `http://127.0.0.1:8080`. The API allows this local dashboard origin for development. The mobile directory contains the Flutter source and dependencies; generate its Android runner once with `cd mobile; flutter create --platforms=android .`, then run `flutter pub get; flutter run --dart-define=SMRITI_API_URL=http://10.0.2.2:8000` on a configured Android emulator. For a physical device, use the computer's LAN IP as the API URL and allow the port through the development firewall.

Register a caregiver through `/auth/register` with a name, email, and password of at least 10 characters, then sign in on the dashboard. Create a patient profile with consent confirmed, generate the one-time patient sign-in code, and give it directly to that patient to link the patient web portal or Flutter app. Do not use real patient data in this development build.

## Game scores and levels

The patient web portal at `/patient.html` and the Flutter patient app each offer ten engagement activities. The backend calculates an activity score from accuracy, normalized response time, and error rate: `0.5 * accuracy + 0.3 * (1 - normalized response time) + 0.2 * (1 - normalized error rate)`. Completing a game advances that game's next level, up to level 10; later levels increase the activity challenge. Scores are engagement features only. There is no trained ML model, clinical threshold, or dementia diagnosis.
## Architecture and scope

See [architecture and editable Mermaid diagrams](docs/diagrams/architecture.md). The synopsis is retained as project context; implementation status is stated above. English and Hindi identifiers can be stored, but translations and speech support have not been integrated.

## Security and limitations

Passwords are hashed with Argon2 and API access uses expiring JWTs. The development fallback JWT secret is intentionally unsuitable for deployment; set a strong secret via environment configuration. The patient model currently supports one caregiver per patient. Clinician authorization, multi-caregiver relationships, consent audit history, audit logs, refresh/revocation, database backup policy, and production security review remain to be implemented before real patient data is used. Alembic migrations create the schema; the API does not create or upgrade database tables automatically.

## Testing

The backend test suite has been executed: 8 passed with `python -m pytest backend/tests -q`. Backend compilation and both dashboard JavaScript syntax checks completed successfully. Tests call FastAPI route functions directly with SQLAlchemy-backed disposable databases; live HTTP and Vercel deployment have not been verified. Python dependencies are installed in `.venv`; Flutter, Dart and Docker were unavailable, so the mobile app has not been compiled.
