#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source dev/synthetic-smoke-guard.sh
[[ "$#" -le 1 ]] || { echo 'Expected at most one synthetic demo URL.' >&2; exit 1; }
base="$(normalize_synthetic_base "${1:-}")"
require_synthetic_env
url="$base/"
response="$(mktemp)"
trap 'rm -f "$response"' EXIT
for attempt in $(seq 1 30); do
  if synthetic_curl --fail --silent --show-error --max-time 10 --output "$response" "$url"; then
    if grep -qiE 'Fatal error|An uncaught Exception|A PHP Error was encountered|A Database Error Occurred' "$response"; then
      echo "Application returned a PHP/database error (response not logged)." >&2
      exit 1
    fi
    if grep -qiE 'SchoolERP|SchooLERP|school' "$response"; then
      echo "PASS: homepage responded without detected PHP/database errors"
      exit 0
    fi
    echo "Homepage responded without expected branding." >&2; exit 1
  fi
  sleep 2
done
echo "FAIL: homepage unavailable" >&2; exit 1
