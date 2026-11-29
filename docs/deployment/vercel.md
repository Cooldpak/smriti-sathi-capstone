# Vercel deployment

The repository is configured for Vercel's Python runtime. `pyproject.toml` points the function entrypoint at `backend.app.main:app`, `.python-version` selects Python 3.12, and `public/` contains the caregiver dashboard served from Vercel's CDN. Vercel's current FastAPI runtime detects the application and routes API requests to one Python Function; static files under `public/` are served from the CDN. See Vercel's [FastAPI deployment guide](https://vercel.com/docs/frameworks/backend/fastapi) and [Python runtime docs](https://vercel.com/docs/functions/runtimes/python).

## Prerequisites

- GitHub repository connected to Vercel.
- Vercel account.
- A persistent PostgreSQL database reachable by Vercel (managed provider of your choice).
- A strong random JWT secret, at least 32 characters.

SQLite is for local development only. Vercel Functions are serverless; do not rely on a local SQLite file for durable application data. The API refuses to initialize on Vercel unless `DATABASE_URL` points to PostgreSQL and `JWT_SECRET` is configured.

## Configure and deploy

1. Push this repository to a private GitHub repository.
2. Import that repository from [Vercel New Project](https://vercel.com/new). Keep the project root at the repository root. Vercel should detect FastAPI from `requirements.txt` and the `tool.vercel.entrypoint` value.
3. Add environment variables for Production, Preview and Development as appropriate:
   - `DATABASE_URL`: PostgreSQL URL, preferably `postgresql+psycopg://...`.
   - `JWT_SECRET`: output of a cryptographically secure random generator (32+ characters).
   - `ACCESS_TOKEN_MINUTES`: optional, defaults to `60`.
4. Before the first deployment, set `DATABASE_URL` locally to the production URL and run `python -m alembic upgrade head` against that database. Keep the URL out of Git and shared logs.
5. Deploy. The dashboard is at `/`; interactive API docs are at `/docs`; health is at `/health`.

Set environment variables before the first deployment so the function can initialize. Do not use demo or patient data until database migrations, access linking for patient/clinician accounts, consent lifecycle, monitoring, and production security review are complete.

## CLI flow

After installing the Vercel CLI and authenticating, run `vercel link` from the repository root, pull environment variables with `vercel env pull .env.local`, then deploy a preview using `vercel`. Deploy production with `vercel --prod`. Keep `.env.local` out of Git.

## Current deployment limitations

The patient Flutter app is not part of the Vercel web deployment; build and distribute it separately through Android tooling. The mobile app queues sessions offline, but reminder notifications and recurring reminder generation are not implemented. Read the README and verification report before treating this as production-ready.
