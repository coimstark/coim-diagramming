# Collaboration server deployment

`coim_collab_server` is an optional server for editing diagrams together. It is a single
native executable that needs no database, Flutter, or other service. It is MIT-licensed and
versioned separately from the SDK.

## Run it

```sh
docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.2.0 .
docker run -d --name coim-collab --read-only --memory 256m \
  -p 127.0.0.1:8080:8080 -v collab_data:/data \
  -e COIM_EDITOR_TOKEN="$COIM_EDITOR_TOKEN" \
  coim-collab-server:0.2.0
```

The image is Distroless and runs as user 65532. A
[Compose example](examples/collab-server/docker-compose.example.yml) is included.

Without Docker:

```sh
cd packages/coim_collab_server
dart compile exe bin/coim_collab_server.dart -o coim_collab_server
COIM_EDITOR_TOKEN=... ./coim_collab_server --data ./collab_data
```

Clients connect to `/collab`. `GET /health` returns status 200 while the server is running.

## Configuration

| Flag | Default | Purpose |
| --- | --- | --- |
| `--host` | `127.0.0.1` (`0.0.0.0` in the image) | Address to bind |
| `--port` | `8080` | Port to bind |
| `--data` | `./collab_data` (`/data` in the image) | Documents and operation logs |
| `--auth-file` | none | Users and roles, see below |
| `--max-message-bytes` | `1048576` | Largest accepted message |
| `--max-ops-per-second` | `60` | Edit limit per connection |
| `--snapshot-every` | `50` | Operations between snapshots; `0` disables them |

## Users and roles

The server refuses to start without at least one credential. For one shared token per role, set
`COIM_OWNER_TOKEN`, `COIM_EDITOR_TOKEN`, `COIM_COMMENTER_TOKEN`, or `COIM_VIEWER_TOKEN`.

For individual users, pass `--auth-file`:

```json
{
  "users": [
    {
      "token": "a-long-random-value",
      "userId": "alice",
      "displayName": "Alice",
      "role": "editor",
      "documentRoles": { "payroll-process": "viewer" }
    }
  ]
}
```

| Role | Read | Comment | Edit | Restore history |
| --- | --- | --- | --- | --- |
| `viewer` | yes | | | |
| `commenter` | yes | yes | | |
| `editor` | yes | yes | yes | |
| `owner` | yes | yes | yes | yes |

**Every valid token can read every document.** `documentRoles` changes what a user may do in a
document but cannot hide it. Run separate servers for groups that must not see each other's
work, or embed the server with your own rules.

## Embed it

To use your existing sign-in, depend on the server from this repository and implement
`CollabAuthProvider`:

```dart
final server = CollabServer(
  authProvider: MyJwtAuthProvider(),
  storage: FileSystemCollabStorage(Directory('/data')),
);
await server.start(port: 8080);
```

All eight domain validators are active by default. Implement `CollabStorage` to store documents
elsewhere.

## Production checklist

- Terminate TLS in a reverse proxy and keep the server on a private address. The proxy must
  forward WebSocket upgrades:

  ```nginx
  location /collab {
      proxy_pass http://127.0.0.1:8080;
      proxy_http_version 1.1;
      proxy_set_header Upgrade $http_upgrade;
      proxy_set_header Connection "upgrade";
      proxy_read_timeout 120s;
  }
  ```

- Run one instance per data directory.
- Back up the data directory. After a restart the server loads the latest snapshot and replays
  later operations.
- Use long random tokens, rotate them, and keep them out of version control.
- Upgrade the server together with your apps; protocol versions must match exactly.
