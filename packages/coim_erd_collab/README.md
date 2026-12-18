# coim_erd_collab

**Tier 4 · Pure-Dart ERD Collaboration Adapter** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Pure-Dart ERD collaboration adapter mapping schema modeling mutations to revisioned `CollabOperation`s plus authoritative server-side ERD structural validation.

## Why Choose `coim_erd_collab`

Connects `HeadlessErdModeler` / `CoimErdController` to `coim_collab_core` and plugs `ErdCollabServerValidator` into `coim_collab_server`.

## Installation

```sh
dart pub add coim_erd_collab
```

## Quick Start

```dart
import 'package:coim_erd_collab/coim_erd_collab.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

void main() {
  final modeler = HeadlessErdModeler()..createBlankSchema(name: 'Shared');
  final adapter = ErdCollabAdapter(
    modeler: modeler,
    documentId: 'schema_1',
    clientId: 'client_1',
    userId: 'alice',
  );
  print('Snapshot length: ${adapter.exportSnapshot().length}');
  adapter.dispose();
  modeler.dispose();
}
```

## Capabilities

- `ErdCollabAdapter` translating table, column, constraint, relationship, note, and group mutations into atomic ops
- `ErdCollabServerValidator` enforcing structural integrity on the collaboration server
- JSON schema snapshot export/import and deterministic replay
- Pure Dart — zero Flutter, BPMN, or FEEL dependencies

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

- **Excluded dependencies:** Zero Flutter, BPMN, or FEEL dependencies.
- **Related packages:**
- `coim_collab_core`
- `coim_collab_server`
- `coim_flutter_erd`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_erd_collab/](https://diagrams.coim.uk/api/coim_erd_collab/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_collab](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_erd_collab)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
