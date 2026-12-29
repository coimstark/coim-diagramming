# coim_collab_server

Optional self-hosted server for editing Coim diagrams together. It keeps the shared
document, orders edits, checks permissions, validates all eight diagram domains, and
stores everything on disk. It does not need Flutter, a database, or any other service.

This package is not published to pub.dev. Run it as a container or a native executable.

```sh
# From the repository root
docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server .
docker run -p 127.0.0.1:8080:8080 -v collab_data:/data \
  -e COIM_EDITOR_TOKEN="$COIM_EDITOR_TOKEN" coim-collab-server
```

Clients connect to `/collab`; `/health` reports status. The server refuses to start
without credentials. See [server deployment](../../docs/server-deployment.md) for
configuration, TLS, backups, and embedding the server in your own Dart service.
