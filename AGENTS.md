# Project guide

To-do app: FastAPI backend (`apps/backend`) + React Router SPA
(`apps/frontend`) talking over OpenAPI, with PostgreSQL, Prometheus and Grafana
(`infra/`). See README.md for how to run it.

## Rules

- The frontend uses pnpm, never npm or npx (`pnpm add`, `pnpm exec`, `pnpm dlx`).
- **All Python must follow the Google Python Style Guide**
  (https://google.github.io/styleguide/pyguide.html). Run
  `uv run ruff check . && uv run ruff format .` in `apps/backend` after every
  change; it enforces part of the guide.
- After changing an endpoint or schema, regenerate the client: `make api` at
  the root exports `apps/backend/openapi.json` and regenerates the frontend
  client from it. Commit both; never edit either by hand.
- After changing a model, add a migration:
  `uv run alembic revision --autogenerate -m "<what changed>"`, then review it.
- Run `make ci` before pushing; CI runs the same targets. Pin new GitHub
  Actions to a full commit SHA with the version in a comment.
- API is RESTful under `/api/v1`. The endpoint function name is the
  operationId, so `def list_todos` becomes `api.v1.listTodos()` in the frontend.
- The servers and SSH key every service shares are defined in
  `infra/platform/`; this service's staging and production in
  `infra/service/`. Change them there, not in Dokploy's dashboard or through
  the MCP server, or the next apply reverts it. Run `terraform fmt` in the
  directory you edited.
- Secrets for Terraform live in gitignored tfvars files
  (`infra/service/secrets.auto.tfvars`, `infra/platform/terraform.tfvars`);
  the `dokploy` MCP server (`.mcp.json`) reads the URL and API key from
  `.env.dokploy`, also gitignored. Never commit them or copy the key anywhere
  else. Confirm with the user before changing anything in the `production`
  environment.
