# Runs the same checks as CI, so `make ci` before pushing means a green build.
# `test` needs PostgreSQL at DATABASE_URL (apps/backend/.env); `make db` starts
# the dev stack's (needs `.env.local`).

BACKEND := apps/backend
FRONTEND := apps/frontend

.PHONY: ci lint test frontend api-client compose workflows images db

ci: lint test frontend api-client compose workflows

lint:
	cd $(BACKEND) && uv run ruff check . && uv run ruff format --check .

test:
	cd $(BACKEND) && uv run alembic upgrade head && uv run alembic check
	cd $(BACKEND) && uv run pytest

frontend:
	cd $(FRONTEND) && pnpm typecheck && pnpm build

api-client:
	scripts/check-api-client.sh

compose:
	docker compose --env-file .env.local.example -f docker-compose.dev.yml config -q
	docker compose --env-file .env.example -f docker-compose.prod.yml config -q

workflows:
	docker run --rm -v "$(CURDIR)":/repo -w /repo rhysd/actionlint:1.7.12

images:
	docker build -f $(BACKEND)/Dockerfile.prod $(BACKEND)
	docker build -f $(FRONTEND)/Dockerfile.prod $(FRONTEND)

db:
	docker compose --env-file .env.local -f docker-compose.dev.yml up -d --wait postgres
