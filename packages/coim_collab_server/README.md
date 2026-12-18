# coim_collab_server

**Tier 3 · Pure-Dart Collaboration Server** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight pure-Dart self-hosted WebSocket collaboration reference server with pluggable authentication, server-side RBAC, idempotent operation sequencing, snapshots, and JSONL persistence.

## Why Choose `coim_collab_server`

Self-host Coim live collaboration using the exact same pure-Dart validation contracts as clients — no mandatory Coim cloud service, minimal container memory footprint.

## Installation

```sh
dart pub add coim_collab_server
```

## Quick Start

```dart
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

Future<void> main() async {
  final server = CollabServer(
    authProvider: StaticTokenAuthProvider(
      tokens: const <String, CollabAuthPrincipal>{
        'dev-owner': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
      },
    ),
    snapshotEveryNOps: 100,
  );
  await server.start(port: 8787);
  print('Listening on ${server.wsUri}');
}
```

## Capabilities

- Authoritative revision sequencing, idempotent `opId` handling, periodic snapshots, and restart recovery
- Pluggable `CollabAuthProvider`, role-based authorization (`owner`, `editor`, `commenter`, `viewer`), and rate/payload limits
- JSONL durable storage (`FileCollabStorage`) or custom storage interface
- Domain-independent — plug in `BpmnCollabServerValidator`, `ErdCollabServerValidator`, or your own validator

## Platform Support

| Platform | Status | Runtime |
| --- | --- | --- |
| Android | Supported | Native Dart / Flutter (no WebView) |
| iOS & iPadOS | Supported | Native Dart / Flutter (no WebView) |
| macOS | Supported | Native Dart / Flutter (no WebView) |
| Windows | Supported | Native Dart / Flutter (no WebView) |
| Linux | Supported | Native Dart / Flutter (no WebView) |
| Web | Not supported | Native-only package |

## Ecosystem Boundaries

- **Excluded dependencies:** Zero Flutter, BPMN, or ERD dependencies. For production, run behind TLS termination and replace `StaticTokenAuthProvider` with your JWT/OIDC provider.
- **Related packages:**
- `coim_collab_core`
- Deployment guide: `docs/server-deployment.md`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_collab_server/](https://diagrams.coim.uk/api/coim_collab_server/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_collab_server](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_collab_server)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
