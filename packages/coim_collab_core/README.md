# coim_collab_core

**Tier 2 · Pure-Dart Collaboration Core** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Domain-independent pure-Dart real-time collaboration protocol with revisioned operations, optimistic local reconciliation, offline queues, conflict records, presence, and WebSocket transport.

## Why Choose `coim_collab_core`

Shared transport-independent sync core for BPMN, ERD, and future Coim domains. Contains zero BPMN, ERD, editing engine, or Flutter dependencies.

## Installation

```sh
dart pub add coim_collab_core
```

## Quick Start

```dart
import 'package:coim_collab_core/coim_collab_core.dart';

void main() {
  const resolver = CollabConflictResolver();
  final op = CollabOperation(
    opId: 'op_1',
    clientId: 'client_a',
    userId: 'alice',
    documentId: 'doc_1',
    baseRevision: 0,
    timestampUtc: DateTime.utc(2026, 12, 19),
    mutations: const <CollabMutation>[
      UpdatePropertiesMutation(elementId: 'task_1', properties: <String, Object?>{'name': 'Review'}),
    ],
  );
  final rebased = resolver.rebaseOperation(
    localOp: op,
    concurrentServerOps: const <CollabOperation>[],
    existingElementIds: const <String>{'task_1'},
    parentMap: const <String, String?>{},
  );
  print('Applied cleanly: ${rebased.applied != null}');
}
```

## Capabilities

- Versioned, serializable `CollabOperation`, `CollabMutation`, `CollabMessage`, and idempotency contracts
- `CollabConflictResolver` implementing explicit semantic conflict policies (concurrent edit/delete/reparent/rewire/undo)
- `CollabSessionController` with offline queueing, reconnect resync, comment threads, presence, and history
- `WebSocketCollabTransport` plus `CollabTransport` interface for custom transports/backends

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

- **Excluded dependencies:** Zero BPMN, ERD, FEEL, `coim_diagram_core`, or Flutter dependencies.
- **Related packages:**
- `coim_collab_server` (self-hosted reference server)
- `coim_flutter_collab` (native Flutter UI)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_collab_core/](https://diagrams.coim.uk/api/coim_collab_core/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_collab_core](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_collab_core)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
