# python-react-starter

[![CD](https://github.com/gabrielemidulla/python-react-starter/actions/workflows/cd.yml/badge.svg)](https://github.com/gabrielemidulla/python-react-starter/actions/workflows/cd.yml)

FastAPI backend + React Router SPA, typed end to end through OpenAPI, with a
to-do app as the example.

```
apps/backend    FastAPI, SQLAlchemy, Alembic, OpenTelemetry (uv)
apps/frontend   React Router SPA, @hey-api/openapi-ts client (pnpm, Node 24)
infra/          Prometheus scrape config, Grafana datasource + dashboard
```

## Run

```sh
# Development: hot reload for both apps. Needs a .env.local (see .env.local.example).
cp .env.local.example .env.local
docker compose --env-file .env.local -f docker-compose.dev.yml up --build

# Production: static frontend behind nginx. Needs a .env (see .env.example).
cp .env.example .env
docker compose -f docker-compose.prod.yml up -d --build
```

Default host ports below; change them in `.env.local` (dev) or `.env` (prod).

| Service    | Dev                   | Prod                  |
| ---------- | --------------------- | --------------------- |
| App        | http://localhost:5173 | http://localhost      |
| API docs   | http://localhost:8000/docs | -                |
| Grafana    | http://localhost:3000 | http://localhost:3000 |
| Prometheus | http://localhost:9090 | -                     |

Migrations run automatically when the backend container starts.

## Changing the API

1. Edit the endpoints in `apps/backend/app/api/v1/`.
2. `make api` exports `apps/backend/openapi.json` and regenerates the client
   from it (no running backend needed). Commit both.
3. Call it: `await api.v1.listTodos()`.

## CI/CD

GitHub Actions, on GitHub-hosted runners:

- **CI** (`.github/workflows/ci.yml`) runs on every pull request: lint, tests
  against PostgreSQL, migrations in sync with the models, frontend typecheck
  and build, API client up to date, Compose and workflow files valid,
  production images build.
- **CD** (`.github/workflows/cd.yml`) runs on every push to `main`: CI, then
  publishes the images to `ghcr.io/<owner>/<repo>/{backend,frontend}`, tagged
  with the commit SHA and `latest`.

Every CI step is a `make` target, so `make ci` runs the same checks locally
(start PostgreSQL first with `make db`). Dependabot keeps dependencies and the
SHA-pinned actions up to date.

## Metrics

HTTP metrics are recorded with OpenTelemetry and scraped by Prometheus from
`backend:8000/metrics` (not exposed through nginx). For custom metrics, see
`apps/backend/app/telemetry.py`.
