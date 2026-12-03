#!/usr/bin/env bash
# Fails if the committed API client is out of date with the backend's schema.
# Regenerates it from a temporary backend, then checks git sees no change.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
generated="apps/frontend/app/api/generated"
port="$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"

# The schema is built from the code alone, so no database is needed.
cd "$root/apps/backend"
DATABASE_URL="postgresql+psycopg://unused@localhost/unused" \
  uv run uvicorn app.main:app --port "$port" --log-level warning &
backend_pid=$!
trap 'kill "$backend_pid"' EXIT

for _ in $(seq 50); do
  curl -sf "http://127.0.0.1:$port/healthz" >/dev/null && break
  sleep 0.2
done

cd "$root/apps/frontend"
BACKEND_URL="http://127.0.0.1:$port" pnpm gen:api >/dev/null

cd "$root"
untracked="$(git ls-files --others --exclude-standard -- "$generated")"
if ! git diff --quiet -- "$generated" || [[ -n "$untracked" ]]; then
  git --no-pager diff --stat -- "$generated"
  [[ -z "$untracked" ]] || echo "New files: $untracked"
  echo "The API client is out of date: run \`pnpm gen:api\` and commit it." >&2
  exit 1
fi
echo "API client is up to date."
