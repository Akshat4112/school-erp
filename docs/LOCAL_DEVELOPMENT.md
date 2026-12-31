# Isolated School ERP compatibility demo

> This legacy project has known security and compatibility limitations. Do not expose it on the Internet, use real records, import the historical SQL archive, or reuse legacy credentials. PHP 7.4 is end-of-life; it is included only for private compatibility debugging.

## Requirements and start

Use a fresh isolated checkout, Docker Engine with Compose v2, Git, Bash, OpenSSL and an available loopback port 8080.

```bash
git clone https://github.com/Akshat4112/school-erp.git
cd school-erp
bash dev/cloud-bootstrap.sh
```

Open `http://localhost:8080/SchoolERP/`. The bootstrap generates a unique Compose project and random credentials in a gitignored local `.env`; use the synthetic demo email and local password written by the script. It does not import, transform or mount the historical SQL archive or original uploads. The three-table fixture supports **home, demo administrator login, dashboard and logout only**, not the full school application.

Never copy older .env credentials or use an existing school database. The seed gate refuses an unexpected schema, nonempty student table or unexpected admin account. The application source mounts are read-only.

## Stop, restart and inspect

In the same isolated checkout use `docker compose -f compose.yaml ps` or `docker compose -f compose.yaml down`; these read the generated project name from .env. Removing volumes is destructive even for synthetic test data. Only delete the disposable demo volume if you explicitly intend to reset it. Do not share logs or the .env file.

## Diagnose 404 / 500 in legacy installations (issues #11, #12, #16, #25, #30, #32, #33)

Linux filesystems distinguish filename case. CodeIgniter's controller/model loader expects capitalized filename initials; use a clean checkout after the normalization rather than renaming files manually on a live installation.

The Apache 2.4 per-directory rewrite uses a relative front-controller substitution; normal DocumentRoot subdirectories no longer require a hard-coded folder name. The bundled demo URL remains `/SchoolERP/`. A manually configured Alias/virtual host may need an appropriate RewriteBase and application base URL. Enable mod_rewrite and allow the relevant overrides; don't copy configuration to production without reviewing it. Existing static files are not rewritten. If PHP's PATH_INFO handling is unavailable, investigate the server/handler configuration with an isolated fictional request rather than blindly rewriting the query string. See [Apache per-directory rewrite documentation](https://httpd.apache.org/docs/2.4/rewrite/htaccess.html).

A 500 after login may have unrelated causes (PHP, session cache, database, role checks or server config). Start with the isolated known synthetic login and original failure's sanitized server error category. Do not include passwords, student data, raw SQL or full logs in public issues. XAMPP is not tested by the Linux-hosted check; a supported Windows test host is still needed.

## Database and PHP extensions (issues #31 and #19)

The current repository contains a historical SQL archive, but it is not an approved installation fixture. The independently authored demo schema is `dev/demo-schema.sql`; it intentionally is not a full database distribution. Further schema reconstruction, migration and authentic workflow tests remain outstanding.

The demo exercises homepage/login/dashboard without mcrypt, not all legacy encryption or other workflows. PHP 7.2 removed the bundled mcrypt extension; installing an old extension is not a production modernization strategy. See [PHP 7.2 migration notes](https://www.php.net/manual/en/migration72.other-changes.php). A supported PHP/framework migration, authorization, CSRF, uploads, data provenance and full workflow tests remain required.

See [Security policy](../SECURITY.md) for private vulnerability reporting.

## Legacy Composer metadata and synthetic smoke guard

The old root Composer metadata was inherited from the CodeIgniter framework
and declared PHPUnit 4/5 and vfsStream 1.1 development tooling. This repository
does not contain the corresponding framework test suite or PHPUnit configuration,
and the isolated demo neither installs Composer packages nor mounts a vendor
directory. The unused root development-only declarations were removed rather
than force-installing old tooling or adding an unrelated PHPUnit migration.
The Dependabot security-update job on the earlier manifest had no installed
version to update because there was no lock or exact requirement. This removal
is not a claim that a vulnerability was patched, that vendored libraries are
secure, or that the legacy runtime is supported. Bundled third-party manifests
and runtime dependencies are unchanged. If a modern Composer test suite is
introduced, use a supported PHP/framework combination and its own reviewed
versioned dependency lock.

The automation scripts `dev/smoke-test.sh` and `dev/test-cloud-auth.sh` now
accept only the documented `http://localhost:8080/SchoolERP/` (or its explicit
IPv4 loopback equivalent), normalize it to `127.0.0.1`, disable curl proxy/config
and do not follow redirects. They require the isolated v1 synthetic environment
markers before any request; authentication additionally requires a single
generated demo password. Never point these scripts at a forwarded/public URL
or a school installation. This guard reduces accidental external requests; it
does not prove a server is a trusted synthetic instance or certify security.
Run the offline destination/environment guard regression with
`bash dev/test-smoke-guards.sh`; it operates on a separate fictional .env and
mock curl, not a network service. The actual existing synthetic integration
sequence still runs locally within the dedicated environment.
