#!/usr/bin/env bash
# Real Apache request routing, independent invented PHP front controller.
set -euo pipefail
cd "$(dirname "$0")/.."
fixture="$(mktemp -d)"
name="schoolerp-routing-$(openssl rand -hex 6)"
trap 'docker rm -f "$name" >/dev/null 2>&1 || true; rm -rf "$fixture"' EXIT
chmod 755 "$fixture"
for prefix in SchoolERP schoolerp alternate; do
  mkdir "$fixture/$prefix"
  cp .htaccess "$fixture/$prefix/.htaccess"
  printf '<?php echo $_SERVER["REQUEST_METHOD"]."|".$_SERVER["REQUEST_URI"]."|".($_POST["marker"] ?? "");' > "$fixture/$prefix/index.php"
  printf 'STATIC-FIXTURE' > "$fixture/$prefix/static.txt"
done
docker run -d --rm --name "$name" -p 127.0.0.1::80 -v "$fixture:/var/www/html:ro" php:8.3-apache bash -c 'a2enmod rewrite >/dev/null; printf "<Directory /var/www/html>\nAllowOverride All\nRequire all granted\n</Directory>\n" >/etc/apache2/conf-available/route-fixture.conf; a2enconf route-fixture >/dev/null; exec apache2-foreground' >/dev/null
port="$(docker port "$name" 80/tcp | cut -d: -f2)"
for _ in $(seq 1 30); do
  if curl --fail -s --max-time 2 "http://127.0.0.1:$port/SchoolERP/static.txt" >/dev/null; then break; fi
  sleep 1
done
for prefix in SchoolERP schoolerp alternate; do
  base="http://127.0.0.1:$port/$prefix"
  test "$(curl --fail -sS "$base/static.txt")" = 'STATIC-FIXTURE'
  test "$(curl --fail -sS "$base/home/admin_login?q=fixture")" = "GET|/$prefix/home/admin_login?q=fixture|"
  test "$(curl --fail -sS --data 'marker=synthetic' "$base/home/admin_login?q=fixture")" = "POST|/$prefix/home/admin_login?q=fixture|synthetic"
done
echo 'PASS: static file and GET/POST/query preservation under three directory prefixes'
