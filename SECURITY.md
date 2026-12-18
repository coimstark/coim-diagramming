# Security Policy

## Supported Versions

| Version | Supported |
| --- | --- |
| `0.1.x` | Yes |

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

- **BPMN XML parsing (`coim_bpmn_moddle`):** Rejects DTD/entity expansion payloads, enforces maximum input size and XML nesting depth limits, and keeps unknown extension content inert.
- **SVG export (`coim_bpmn_viewer_core`, `coim_erd_core`):** Escapes XML text/attributes and sanitizes `color:*` / `bioc:*` CSS color values against `url(...)`, `expression(...)`, and script injection.
- **Self-hosted collaboration server (`coim_collab_server`):** Enforces authentication, document-level RBAC (`owner`, `editor`, `commenter`, `viewer`), rate limiting, and payload size limits server-side. For production deployments, always terminate TLS (`wss://`) in a reverse proxy and replace `StaticTokenAuthProvider` with your JWT/OIDC/session verifier.
- **Offline core SDKs:** Core viewer and editor packages perform zero mandatory network calls, telemetry, or dynamic JavaScript execution.
