# Security Policy

## Supported Versions

| Version | Supported |
| --- | --- |
| `0.2.x` | Yes |
| `0.1.x` | No; moved to `coim_diagram_flutter` 0.2 |

## Reporting a Vulnerability

Please **do not** open a public GitHub issue for security vulnerabilities.

Instead, report suspected vulnerabilities privately using **GitHub Security Advisories**:

- [https://github.com/coimstark/coim-diagramming/security/advisories/new](https://github.com/coimstark/coim-diagramming/security/advisories/new)

Include:

- Affected package name(s) and version(s)
- Minimal reproduction input (e.g. XML/SQL payload or collaboration message)
- Expected vs actual behavior and potential impact

We aim to acknowledge reports within **3 business days** and coordinate fixes and
advisories responsibly.

## Security Model & Hardening Notes

- **XML import:** Rejects DTDs and entity expansion, limits input size and nesting depth, and keeps unknown extension content inert.
- **SVG export:** Escapes text and attributes and accepts only safe color values, which blocks `url(...)`, `expression(...)`, and script injection.
- **Collaboration server:** Refuses to start without credentials and enforces authentication, roles, rate limits, and message size on the server. Every valid user can read every document, so run separate servers for groups that must not see each other's work. Terminate TLS in a reverse proxy.
- **SDK:** Makes no network requests, sends no telemetry, and executes no scripts.
