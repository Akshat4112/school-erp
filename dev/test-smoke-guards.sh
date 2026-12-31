#!/usr/bin/env bash
# Offline synthetic guard checks. No real network request is performed.
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
mkdir -p "$fixture/dev" "$fixture/bin"
cp dev/synthetic-smoke-guard.sh dev/smoke-test.sh dev/test-cloud-auth.sh "$fixture/dev/"
export SCHOOLERP_GUARD_TEST_MARKER="$fixture/curl-invoked"
cat > "$fixture/bin/curl" <<'STUB'
#!/usr/bin/env bash
# Every call is detectable; the only supported success is the home smoke.
printf '%s\n' "$@" >> "$SCHOOLERP_GUARD_TEST_MARKER"
output=
while [[ $# -gt 0 ]]; do
  if [[ "$1" == --output && $# -ge 2 ]]; then
    output="$2"
    shift
  fi
  shift
done
[[ -n "$output" ]] || exit 96
printf 'SchoolERP fictional homepage\n' > "$output"
STUB
chmod 700 "$fixture/bin/curl"
export PATH="$fixture/bin:$PATH"

cd "$fixture"
source dev/synthetic-smoke-guard.sh
synthetic_env() {
  {
    printf 'SCHOOLERP_DEMO_SCHEMA_VERSION=schoolerp-independent-demo-v1\n'
    printf 'COMPOSE_PROJECT_NAME=schoolerp-synthetic-0123456789abcdef\n'
    printf 'SCHOOLERP_DEMO_ADMIN_PASSWORD=%048d\n' 0
  } > .env
}
expect_refused() {
  local script="$1"
  shift
  rm -f "$SCHOOLERP_GUARD_TEST_MARKER"
  if bash "$script" "$@" >"$fixture/guard-output" 2>&1; then
    echo 'Expected guard refusal.' >&2; exit 1
  fi
  [[ ! -e "$SCHOOLERP_GUARD_TEST_MARKER" ]] ||
    { echo 'Guard attempted curl before refusing inputs.' >&2; exit 1; }
}

# Normalize the documented URL to a literal local address.
test "$(normalize_synthetic_base http://localhost:8080/SchoolERP/)" = 'http://127.0.0.1:8080/SchoolERP'
test "$(normalize_synthetic_base http://127.0.0.1:8080/SchoolERP)" = 'http://127.0.0.1:8080/SchoolERP'
synthetic_env
for script in dev/smoke-test.sh dev/test-cloud-auth.sh; do
  for url in \
    'https://forwarded.example.invalid/SchoolERP/' \
    'http://127.0.0.1.example.invalid:8080/SchoolERP/' \
    'http://localhost:8080@example.invalid/SchoolERP/' \
    'http://localhost:9090/SchoolERP/' \
    'http://localhost:8080/SchoolERP/?query=synthetic' \
    'http://localhost:8080/Other/' \
    'file:///SchoolERP/'; do
    expect_refused "$script" "$url"
  done
  expect_refused "$script" 'http://localhost:8080/SchoolERP/' extra
  rm .env
  expect_refused "$script"
  synthetic_env
  sed -i 's/^SCHOOLERP_DEMO_SCHEMA_VERSION=.*/SCHOOLERP_DEMO_SCHEMA_VERSION=old/' .env
  expect_refused "$script"
  synthetic_env
  printf 'SCHOOLERP_DEMO_SCHEMA_VERSION=schoolerp-independent-demo-v1\n' >> .env
  expect_refused "$script"
  synthetic_env
  sed -i 's/^COMPOSE_PROJECT_NAME=.*/COMPOSE_PROJECT_NAME=another-project/' .env
  expect_refused "$script"
  synthetic_env
  printf 'COMPOSE_PROJECT_NAME=another-project\n' >> .env
  expect_refused "$script"
  synthetic_env
  mv .env private-fixture.env
  ln -s private-fixture.env .env
  expect_refused "$script"
  rm .env private-fixture.env
  synthetic_env
done

printf 'SCHOOLERP_DEMO_ADMIN_PASSWORD=not-a-generated-password\n' >> .env
expect_refused dev/test-cloud-auth.sh
synthetic_env
sed -i 's/^SCHOOLERP_DEMO_ADMIN_PASSWORD=.*/SCHOOLERP_DEMO_ADMIN_PASSWORD=not-generated/' .env
expect_refused dev/test-cloud-auth.sh

# Verify valid local homepage mode reaches only our stub, with hardcoded
# no-proxy/no-config HTTP arguments and numeric loopback URL.
synthetic_env
rm -f "$SCHOOLERP_GUARD_TEST_MARKER"
bash dev/smoke-test.sh 'http://localhost:8080/SchoolERP/'
grep -Fxq -- '-q' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- '--noproxy' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- '*' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- '--proto' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- '=http' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- '--max-redirs' "$SCHOOLERP_GUARD_TEST_MARKER"
grep -Fxq -- 'http://127.0.0.1:8080/SchoolERP/' "$SCHOOLERP_GUARD_TEST_MARKER"
echo 'PASS: offline synthetic destination/environment guards; only the mocked local home probe ran'
