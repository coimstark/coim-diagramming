# Self-Hosted Collaboration Server Deployment Guide

`coim_collab_server` is an optional, lightweight, pure-Dart WebSocket server for
live collaborative BPMN and ERD editing. Standalone Coim viewers and editors
work **100% offline** with no server required.

> **Open-Source vs Future Managed Offering:** `coim_collab_server` is MIT-licensed
> for self-hosting on your own infrastructure with zero mandatory Coim cloud
> dependencies. Coim does **not** operate a mandatory public managed backend for
> this open-source SDK (managed hosting may be offered separately in the future
> if operational demand justifies it).

## Architecture & Protocol

- **Transport:** WebSocket (`ws://` on private loopback / TLS-terminated internal network; `wss://` externally).
- **Wire Protocol:** Versioned JSON envelopes defined in `coim_collab_core` (`CollabMessage`). Protocol mismatches are rejected cleanly with structured error messages.
- **Sequencing:** Authoritative per-document monotonically increasing revisions with idempotent `opId` deduplication.
- **Ephemeral vs Durable:** Cursors, selections, follow state, and drag previews stay ephemeral (never written to durable operation logs).
- **Domain Adapters:** Attach `BpmnCollabServerValidator` (`coim_bpmn_collab`) and/or `ErdCollabServerValidator` (`coim_erd_collab`) to validate structural graph integrity server-side without rejecting valid authoring intermediates.

## Authentication & Authorization Integration

The CLI binary supports `--host`, `--port`, and `--data` flags plus development token environment variables (`COIM_EDITOR_TOKEN`, `COIM_VIEWER_TOKEN`). For production:

1. Embed `CollabServer` in your Dart service binary and implement `CollabAuthProvider` to verify your existing JWT, OIDC, or session token.
2. Return a `CollabAuthPrincipal` with `userId`, `displayName`, and document-scoped `CollabRole`:
   - `owner`: read, edit, comment, restore revision history
   - `editor`: read, edit, comment
   - `commenter`: read, comment
   - `viewer`: read-only live monitoring
3. Authorization is enforced **server-side** on every incoming mutation, comment, and history restore — never rely solely on client-side UI hiding.

## Container Deployment (Recommended)

Build the minimal non-root AOT container from the repository root:

```sh
docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.1.0 .
```

See [`docs/examples/collab-server/docker-compose.example.yml`](examples/collab-server/docker-compose.example.yml) for a full example behind a TLS reverse proxy with persistent storage (`/data`) and strict resource limits (`256 MiB` RAM cap).

### TLS Termination (Reverse Proxy)

Always terminate TLS in Nginx, Caddy, Traefik, or your cloud load balancer in front of `coim_collab_server`:

```nginx
location /ws {
    proxy_pass http://collab:8080;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 120s;
    proxy_send_timeout 120s;
}
```

## Persistence, Snapshots, Backup & Recovery

- Configure `FileSystemCollabStorage(Directory('/data'))` (or mount `/data` in Docker) so durable operation logs and periodic snapshots survive restarts.
- Snapshots are taken every `snapshotEveryNOps` revisions (default `250`). On startup, the server restores the latest snapshot and replays subsequent durable operations automatically.
- **Backups:** Periodically snapshot/archive the `/data` volume (e.g. `tar -czf backup.tar.gz /data` or volume snapshots). Keep off-host encrypted backups with retention matching your compliance policy.
- **Custom Storage:** Implement `CollabStorage` to store operations and snapshots in PostgreSQL, SQLite, or object storage.

## Resource Limits & Operational Security

- Bind the container to an internal Docker network or `127.0.0.1` so only your TLS reverse proxy can reach port `8080`.
- Set conservative container limits (`mem_limit: 256m`, CPU quota as appropriate) and configure `maxOpsPerSecond` and maximum message payload size on `CollabServer` to mitigate abuse.
- Rotate auth tokens/signing keys regularly and monitor `/healthz` (or HTTP probe status), WebSocket disconnect spikes, and disk growth in `/data`.
- Do not commit production tokens or `.env` files to version control.
