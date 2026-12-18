# coim_diagram_flutter

**Tier 3 · Flutter Editing Foundation** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Native Flutter interactive diagram editing layer extending `coim_diagram_flutter_viewer` with element drag/resize, marquee lasso, space tool, bendpoint editing, alignment guides, edge auto-scroll, and direct editing.

## Why Choose `coim_diagram_flutter`

Reusable interaction layer consumed by `coim_flutter_bpmn` and `coim_flutter_erd`. Viewer-only packages never depend on this package.

## Installation

```sh
flutter pub add coim_diagram_flutter
```

## Quick Start

```dart
import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:flutter/material.dart';

void main() {
  final diagram = Diagram();
  final root = diagram.elementFactory.createRoot(id: 'root');
  diagram.canvas.addRootElement(root, activate: true);
  runApp(MaterialApp(home: Scaffold(body: DiagramCanvasWidget(diagram: diagram))));
}
```

## Capabilities

- Mobile-first & desktop gestures: drag, resize handles, marquee lasso, connect, bendpoint manipulation
- Zoom-independent touch targets, snapping, alignment guides, edge auto-scroll, and haptics hooks
- Inline direct label editing, keyboard shortcut bindings, and focus management
- Zero domain-specific (BPMN/ERD/FEEL/collab) dependencies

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

- **Excluded dependencies:** Does not include BPMN, ERD, FEEL, or collaboration packages.
- **Related packages:**
- `coim_diagram_flutter_viewer`
- `coim_flutter_bpmn`
- `coim_flutter_erd`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_diagram_flutter/](https://diagrams.coim.uk/api/coim_diagram_flutter/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_flutter](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_flutter)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
