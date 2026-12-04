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
docker compose --env-file .env.local -f docker-compose.local.yml up --build
```

Default host ports below; change them in `.env.local`.

| Service    | URL                        |
| ---------- | -------------------------- |
| App        | http://localhost:5173      |
| API docs   | http://localhost:8000/docs |
| Grafana    | http://localhost:3000      |
| Prometheus | http://localhost:9090      |

Migrations run automatically when the backend container starts.

## Changing the API

1. Edit the endpoints in `apps/backend/app/api/v1/`.
2. `make api` exports `apps/backend/openapi.json` and regenerates the client
   from it (no running backend needed). Commit both.
3. Call it: `await api.v1.listTodos()`.

## Deploy

Staging and production run on [Dokploy](https://dokploy.com), configured with
Terraform in `infra/dokploy/`. One Dokploy project, `todo`, has an environment
per env file, each with three services: `backend` and `frontend` (the images
CD publishes) and `postgres`. Traefik serves each environment on one hostname,
sending `/api` to the backend and everything else to the frontend.

Apps run on servers Dokploy reaches over SSH, never on the Dokploy machine
itself. Staging and production can share a server or have one each: set
`SERVER_IP` in each env file. Terraform registers each server once and sets it
up (Docker, Traefik) when it is created.

```sh
cp .env.dokploy.example .env.dokploy   # Dokploy URL, API key, SSH key
cp .env.staging.example .env.staging   # server, domain, database
cp .env.prod.example .env.prod
make deploy
```

Dokploy logs in to the servers with the key in `SSH_KEY_FILE`; add its public
key to each server's `authorized_keys`. Images are pulled from
`image_registry` in `infra/dokploy/terraform.tfvars`: point it at your own. To
keep them private, set `REGISTRY_USERNAME` and `REGISTRY_PASSWORD` (on GHCR, a
classic token with only `read:packages`).

**Releasing.** `infra/dokploy/terraform.tfvars` sets the image tag each
environment runs. Staging follows `latest`. To release, set `production` to the
commit SHA running on staging, in a pull request; applying it rolls the new
images out.

## CI/CD

GitHub Actions, on GitHub-hosted runners:

- **CI** (`.github/workflows/ci.yml`) runs on every pull request: lint, tests
  against PostgreSQL, migrations in sync with the models, frontend typecheck
  and build, API client up to date, local Compose and workflow files valid,
  production images build.
- **CD** (`.github/workflows/cd.yml`) runs on every push to `main`: CI, then
  publishes the images to `ghcr.io/<owner>/<repo>/{backend,frontend}`, tagged
  with the commit SHA and `latest`.

Every CI step is a `make` target, so `make ci` runs the same checks locally
(start PostgreSQL first with `make db`). Dependabot keeps dependencies and the
SHA-pinned actions up to date.

## Metrics

HTTP metrics are recorded with OpenTelemetry and scraped by Prometheus from
`backend:8000/metrics` (not exposed: only `/api` is routed to the backend). For custom metrics, see
`apps/backend/app/telemetry.py`.
