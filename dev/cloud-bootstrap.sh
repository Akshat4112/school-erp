#!/usr/bin/env bash
# Private, disposable synthetic-only compatibility setup.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
if [[ ! -f .env ]]; then
  {
    printf 'SCHOOLERP_DEMO_SCHEMA_VERSION=schoolerp-independent-demo-v1\n'
    printf 'COMPOSE_PROJECT_NAME=schoolerp-synthetic-%s\n' "$(openssl rand -hex 8)"
    printf 'SCHOOLERP_DB_PASSWORD=%s\n' "$(openssl rand -hex 24)"
    printf 'SCHOOLERP_DB_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 24)"
    printf 'SCHOOLERP_DEMO_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 24)"
  } > .env
fi
# Do not reuse env files from the older demo, or attach to another project's DB.
grep -qx 'SCHOOLERP_DEMO_SCHEMA_VERSION=schoolerp-independent-demo-v1' .env ||
  { echo 'Refusing existing non-v1 .env; use a fresh isolated checkout.' >&2; exit 1; }
grep -Eq '^COMPOSE_PROJECT_NAME=schoolerp-synthetic-[a-f0-9]{16}$' .env ||
  { echo 'Refusing non-synthetic project name.' >&2; exit 1; }
project="$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' .env)"
[[ "$project" =~ ^schoolerp-synthetic-[a-f0-9]{16}$ ]] ||
  { echo 'Invalid or duplicate project name.' >&2; exit 1; }
if [[ -n "${CODESPACE_NAME:-}" ]]; then
  cloud_base="https://${CODESPACE_NAME}-8080.app.github.dev/SchoolERP/"
  if grep -q '^SCHOOLERP_BASE_URL=' .env; then
    sed -i "s|^SCHOOLERP_BASE_URL=.*|SCHOOLERP_BASE_URL=${cloud_base}|" .env
  else
    printf 'SCHOOLERP_BASE_URL=%s\n' "$cloud_base" >> .env
  fi
fi
# Explicit project and compose file; no implicit overrides or original dump access.
# Shell variables with these names override the .env values; reject that ambiguity.
for key in SCHOOLERP_DB_PASSWORD SCHOOLERP_DB_ROOT_PASSWORD SCHOOLERP_DEMO_ADMIN_PASSWORD SCHOOLERP_DEMO_SCHEMA_VERSION SCHOOLERP_BASE_URL; do
  if [[ -v "$key" ]]; then
    echo "Unset exported $key before bootstrapping the private demo." >&2
    exit 1
  fi
done
docker compose -p "$project" -f compose.yaml up -d --build
docker compose -p "$project" -f compose.yaml exec -T web php /opt/schoolerp/seed-demo-admin.php
bash dev/smoke-test.sh
bash dev/test-cloud-auth.sh
printf '\nPrivate synthetic demo ready. Open port 8080, then /SchoolERP/.\n'
printf 'Demo email: cloud-demo@school.invalid; password is stored in .env (not in Git).\n'
