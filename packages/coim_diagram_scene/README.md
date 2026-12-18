# coim_diagram_scene

**Tier 1 · Pure-Dart Foundation** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Domain-independent pure-Dart diagram scene graph, geometry primitives, spatial index (`R-tree` / grid), selection, search, and read-only canvas contracts for the Coim ecosystem.

## Why Choose `coim_diagram_scene`

Foundation package used by both lightweight viewers and full modeling SDKs across BPMN, ERD, and future Coim domains. Contains zero domain assumptions, zero editing engine, and zero Flutter imports.

## Installation

```sh
dart pub add coim_diagram_scene
```

## Quick Start

```dart
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

void main() {
  final scene = DiagramScene();
  final root = scene.elementFactory.createRoot(id: 'root');
  scene.canvas.addRootElement(root, activate: true);
  scene.canvas.addShape(
    scene.elementFactory.createShape(id: 'node_1', x: 40, y: 40, width: 120, height: 60),
    root,
  );
  print('Coim DiagramScene elements: ${scene.elementRegistry.length}');
  scene.dispose();
}
```

## Capabilities

- Immutable/observable `DiagramScene`, `DiagramElement`, `DiagramShape`, `DiagramConnection`, `DiagramLabel`
- 2D geometry utilities (`DiagramPoint`, `DiagramSize`, `DiagramBounds`), hit testing, and spatial indexing
- `ElementRegistry`, `Selection`, `DiagramSearch`, `EventBus`, and read-only `Canvas` contracts
- Pure Dart — zero `package:flutter`, `dart:ui`, `dart:io`, `dart:html`, `dart:js`, or `dart:ffi` dependencies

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

- **Excluded dependencies:** Does not include editing commands (`CommandStack`), Flutter widgets, BPMN, ERD, FEEL, or collaboration.
- **Related packages:**
- `coim_diagram_core` (editing engine)
- `coim_diagram_flutter_viewer` (Flutter read-only canvas)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_diagram_scene/](https://diagrams.coim.uk/api/coim_diagram_scene/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_scene](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_scene)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
