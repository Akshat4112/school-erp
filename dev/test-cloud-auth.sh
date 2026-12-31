#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source dev/synthetic-smoke-guard.sh
[[ "$#" -le 1 ]] || { echo 'Expected at most one synthetic demo URL.' >&2; exit 1; }
base="$(normalize_synthetic_base "${1:-}")"
require_synthetic_env
[[ "$(grep -c '^SCHOOLERP_DEMO_ADMIN_PASSWORD=' .env || true)" == 1 ]] ||
  { echo 'Refusing ambiguous or missing synthetic demo password.' >&2; exit 1; }
jar="$(mktemp)"
response="$(mktemp)"
headers="$(mktemp)"
trap 'rm -f "$jar" "$response" "$headers"' EXIT
password="$(sed -n 's/^SCHOOLERP_DEMO_ADMIN_PASSWORD=//p' .env)"
[[ "$password" =~ ^[a-f0-9]{48}$ ]] || { echo "Invalid generated demo password." >&2; exit 1; }
request() {
  local status
  status="$(synthetic_curl -sS --max-time 15 -D "$headers" -o "$response" -w '%{http_code}' "$@")"
  if grep -qiE 'Fatal error|An uncaught Exception|A PHP Error was encountered|A Database Error Occurred' "$response"; then
    echo 'PHP/database error (response not logged).' >&2; exit 1
  fi
  printf '%s' "$status"
}
expect_redirect() {
  local status="$1" destination="$2"
  [[ "$status" == 302 || "$status" == 303 || "$status" == 307 ]] ||
    { echo "Expected redirect; got HTTP $status" >&2; exit 1; }
  grep -Ei "^Location:" "$headers" | tr -d '\r' | grep -Eq "/$destination/?$" ||
    { echo "Redirect destination mismatch." >&2; exit 1; }
}
status="$(request "$base/certificates/dashboard")"
expect_redirect "$status" home
status="$(request "$base/dashboard")"
expect_redirect "$status" home
status="$(request --data-urlencode 'email=cloud-demo@school.invalid' --data-urlencode 'password=wrong-synthetic-password' -c "$jar" -b "$jar" "$base/home/admin_login")"
expect_redirect "$status" home
status="$(request -c "$jar" -b "$jar" "$base/dashboard")"
expect_redirect "$status" home
status="$(request --data-urlencode 'email=cloud-demo@school.invalid' --data-urlencode "password=$password" -c "$jar" -b "$jar" "$base/home/admin_login")"
expect_redirect "$status" dashboard
status="$(request -c "$jar" -b "$jar" "$base/dashboard")"
[[ "$status" == 200 ]] || { echo "Expected authenticated dashboard; got $status" >&2; exit 1; }
grep -q 'Cloud Demo Administrator' "$response" || { echo 'Missing synthetic logged-in identity.' >&2; exit 1; }
status="$(request -c "$jar" -b "$jar" "$base/dashboard/logout")"
expect_redirect "$status" home
status="$(request -c "$jar" -b "$jar" "$base/dashboard")"
expect_redirect "$status" home
status="$(request "$base/application/config/database.php")"
[[ "$status" == 403 ]] || { echo "Expected denied application source; got $status" >&2; exit 1; }
for private_path in /dev/seed-demo-admin.php /.git/config /school_erp.sql; do
  status="$(request "$base$private_path")"
  [[ "$status" == 403 || "$status" == 404 ]] ||
    { echo "Unexpected status for a nonpublic demo path: $status" >&2; exit 1; }
done
echo "PASS: anonymous route, wrong password, valid login, dashboard, logout and no served private demo inputs"
