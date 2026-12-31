#!/usr/bin/env bash
# Shared guard for the private synthetic smoke checks. Source, do not execute.
# Browser forwarding is separate: automated HTTP probes stay on IPv4 loopback.
normalize_synthetic_base() {
  local requested="${1:-http://localhost:8080/SchoolERP/}"
  case "${requested%/}" in
    http://localhost:8080/SchoolERP|http://127.0.0.1:8080/SchoolERP)
      printf '%s' 'http://127.0.0.1:8080/SchoolERP'
      ;;
    *)
      echo 'Refusing non-local synthetic demo URL; use the documented loopback endpoint.' >&2
      return 1
      ;;
  esac
}

require_synthetic_env() {
  local marker project
  if [[ ! -f .env || -L .env ]]; then
    echo 'Refusing missing or symlinked synthetic .env.' >&2
    return 1
  fi
  if [[ "$(grep -c '^SCHOOLERP_DEMO_SCHEMA_VERSION=' .env || true)" != 1 ||
        "$(grep -c '^COMPOSE_PROJECT_NAME=' .env || true)" != 1 ]]; then
    echo 'Refusing ambiguous or missing synthetic environment markers.' >&2
    return 1
  fi
  marker="$(sed -n 's/^SCHOOLERP_DEMO_SCHEMA_VERSION=//p' .env)"
  project="$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' .env)"
  if [[ "$marker" != schoolerp-independent-demo-v1 ||
        ! "$project" =~ ^schoolerp-synthetic-[a-f0-9]{16}$ ]]; then
    echo 'Refusing non-synthetic .env; use the isolated bootstrap.' >&2
    return 1
  fi
}

# -q disables ~/.curlrc; no proxy, HTTP only, no redirect following.
# The caller must pass the normalized, fixed numeric-loopback URL.
synthetic_curl() {
  curl -q --noproxy '*' --proto '=http' --max-redirs 0 "$@"
}
