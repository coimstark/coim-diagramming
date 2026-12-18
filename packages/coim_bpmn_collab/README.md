# coim_bpmn_collab

**Tier 4 · Pure-Dart BPMN Collaboration Adapter** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Pure-Dart BPMN collaboration adapter mapping `CommandStack` transactions to revisioned `CollabOperation`s plus authoritative server-side BPMN structural validation.

## Why Choose `coim_bpmn_collab`

Connects `HeadlessBpmnModeler` / `CoimBpmnController` to `coim_collab_core` and plugs `BpmnCollabServerValidator` into `coim_collab_server`.

## Installation

```sh
dart pub add coim_bpmn_collab
```

## Quick Start

```dart
import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';

void main() {
  final modeler = HeadlessBpmnModeler()..createDiagram();
  final adapter = BpmnCollabAdapter(
    modeler: modeler,
    documentId: 'order_flow',
    clientId: 'client_1',
    userId: 'alice',
  );
  print('Snapshot length: ${adapter.exportSnapshot().length}');
  adapter.dispose();
  modeler.dispose();
}
```

## Capabilities

- `BpmnCollabAdapter` translating create/move/resize/connect/property/delete transactions into atomic ops
- `BpmnCollabServerValidator` enforcing server-side BPMN structural integrity without blocking valid authoring intermediates
- XML snapshot export/import and semantic reconciliation hooks
- Pure Dart — zero Flutter or ERD dependencies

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

- **Excluded dependencies:** Zero Flutter or ERD dependencies.
- **Related packages:**
- `coim_collab_core`
- `coim_collab_server`
- `coim_flutter_bpmn`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_bpmn_collab/](https://diagrams.coim.uk/api/coim_bpmn_collab/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_collab](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_collab)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
