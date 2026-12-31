# SchoolERP

SchoolERP is a legacy CodeIgniter school administration project containing admissions, fees, reporting, attendance, library and other historical modules.

**Not supported for public or production deployment.** Do not reuse old credentials, import historical student/staff records or deploy the legacy runtime to the Internet.

## Private synthetic compatibility demo

- [Local setup and troubleshooting](docs/LOCAL_DEVELOPMENT.md)
- [Browser-only private development](docs/CLOUD_DEVELOPMENT.md)
- [Security reporting policy](SECURITY.md)

In a fresh isolated checkout, launch the deliberately narrow synthetic demo with:

```bash
bash dev/cloud-bootstrap.sh
```

It creates a random fictional administrator and a small independently authored schema for homepage, login, dashboard and logout tests. It does not read or import the historical database archive. More business workflow tests, secure account migration, supported PHP/framework upgrades and provenance checks are required before any broader release.

Report reproducible ordinary errors with sanitized details. For potential vulnerabilities, follow the private security reporting instructions, not a public issue with sensitive details.
