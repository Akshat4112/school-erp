# Private browser-only compatibility demo

Use [GitHub Codespaces](https://github.com/Akshat4112/school-erp) only if you choose to provision a workspace; usage may incur charges. Keep its forwarded port private and never deploy the legacy runtime publicly. The workspace uses the same [local bootstrap](LOCAL_DEVELOPMENT.md), a unique Compose project and independently authored synthetic schema. It does not load the historical SQL archive or original uploads.

1. Choose the reviewed branch from **Code → Codespaces** and create a private workspace if you have approved compute usage.
2. Run `bash dev/cloud-bootstrap.sh` if setup has not already run.
3. In the Ports tab open port 8080 with `/SchoolERP/` appended. Keep its visibility private.
4. Sign in with the generated fictional demo administrator and password in local .env. Do not share credentials.

The hosted integration checks cover the private compatibility sequence (home, wrong credential refusal, correct synthetic login, dashboard and logout), empty student fixture, schema marker, PHP lint and actual Apache routing under three synthetic prefixes. They do not validate production security, complete ERP features, physical Windows/XAMPP, or actual Codespaces forwarding. The original archive is omitted from the checkout used by integration tests; no screenshots, database files or logs are uploaded.

Shutdown and limitations: see [local development](LOCAL_DEVELOPMENT.md) and [security policy](../SECURITY.md).

The interactive forwarded browser URL remains the private Codespaces URL from
the Ports panel. Automated smoke/authentication probes run **inside the
workspace using local loopback port 8080 only**, not the forwarded URL. The
bootstrap sets the application base URL for redirects, while the probes do not
follow those redirects or send demo credentials to a public/forwarded address.
Do not pass the browser URL to the smoke scripts.
